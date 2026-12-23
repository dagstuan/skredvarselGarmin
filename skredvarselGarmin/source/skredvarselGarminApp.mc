import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

using Toybox.WatchUi as Ui;
using Toybox.Background;
using Toybox.Time.Gregorian;
using Toybox.Time;
using Toybox.Position;

// Starts the background fetch as soon as it may run: background runs must
// be at least 5 minutes apart. Replaces the regular sync until that run, which
// registers it again (see ServiceDelegate.onTemporalEvent).
(:glance)
function requestBackgroundFetchNow() as Void {
  if ($.getEnableBackgroundFetching() == false) {
    return;
  }
  var at = Time.now().value();
  var lastRun = Background.getLastTemporalEventTime();
  if (lastRun != null && lastRun.value() + 5 * 60 > at) {
    at = lastRun.value() + 5 * 60;
  }
  try {
    Background.registerForTemporalEvent(new Time.Moment(at));
  } catch (ex instanceof Lang.Exception) {
    if ($.Debug) {
      $.log("Couldn't start the background fetch: " + ex.getErrorMessage());
    }
  }
}

// Registers the background sync, or removes it. Called when the app starts
// and when the settings change.
(:glance)
function registerTemporalEvent() {
  var monkeyVersion = System.getDeviceSettings().monkeyVersion;
  if (
    monkeyVersion[0] < 4 &&
    !(monkeyVersion[0] >= 3 && monkeyVersion[1] >= 2)
  ) {
    if ($.Debug) {
      $.log(
        Lang.format(
          "Api version $1$.$2$.$3$. No background storage support. Skipping temporal event registration.",
          monkeyVersion
        )
      );
    }
    return;
  }

  $.scheduleBackgroundFetch(true);
}

// Registers the background sync to run regularly, more rarely in the summer. If
// it has never run and runImmediatelyIfNew is true, registers it to run at once
// instead: that run then registers the regular one. Removes it, and returns
// false, if background fetching is off or there's no subscription.
(:glance,:background)
function scheduleBackgroundFetch(runImmediatelyIfNew as Boolean) as Boolean {
  if (
    $.getEnableBackgroundFetching() == false ||
    $.getHasSubscription() == false
  ) {
    if ($.Debug) {
      $.log(
        "Background fetching disabled or no subscription. Removing temporal event."
      );
    }

    Background.deleteTemporalEvent();
    return false;
  }

  if (runImmediatelyIfNew && Background.getLastTemporalEventTime() == null) {
    if ($.Debug) {
      $.log("Background refresh never done. Running immediately.");
    }

    Background.registerForTemporalEvent(new Time.Moment(Time.now().value()));
    return true;
  }

  var month = Gregorian.info(Time.now(), Time.FORMAT_SHORT).month as Number;
  var refreshInterval =
    month > 5 && month < 12
      ? Gregorian.SECONDS_PER_HOUR * 12
      : Gregorian.SECONDS_PER_HOUR;
  // A one-shot run is a Moment, whose value is never as small as an interval.
  var registeredEvent = Background.getTemporalEventRegisteredTime();
  if (registeredEvent == null || registeredEvent.value() != refreshInterval) {
    if ($.Debug) {
      $.log(
        Lang.format("Registering temporal event every $1$ seconds", [
          refreshInterval,
        ])
      );
    }

    Background.registerForTemporalEvent(new Time.Duration(refreshInterval));
  }
  return true;
}

function getInitialViewAndDelegate() as [Ui.Views, Ui.InputDelegates?] {
  var deviceSettings = System.getDeviceSettings();
  if (
    deviceSettings has :isGlanceModeEnabled &&
    deviceSettings.isGlanceModeEnabled
  ) {
    var monkeyVersion = deviceSettings.monkeyVersion;

    if (monkeyVersion[0] < 4) {
      // CIQ less than 4 does not support having a menu as
      // a main view. Need to use an intermediate view.
      return [new IntermediateBaseView(), null];
    }

    var menu = new ForecastMenu();
    return [menu, new ForecastMenuDelegate(menu)];
  }

  return [new WidgetView(), new WidgetViewDelegate()];
}

function switchToInitialView(transition as Ui.SlideType) {
  $.registerTemporalEvent();

  var initialViewAndDelegate = $.getInitialViewAndDelegate();

  Ui.switchToView(
    initialViewAndDelegate[0],
    initialViewAndDelegate[1],
    transition
  );
}

var startupWorkDone as Boolean = false;
// The forecast list while it's shown, so a GPS fix can refresh its location
// forecast (see onPosition).
var forecastMenu as ForecastMenu?;
// Where the watch is, from a GPS fix not handled yet (see onPosition).
var gpsPosition as [Double, Double]?;

// Startup work that doesn't need to be done before the first view is drawn:
// the complication update and the position check took about 110 ms of the
// 400 ms before the forecast list showed on a fenix 8. The forecast list
// calls this right after its first frame, and a timer after 2 seconds in case
// another view is shown.
function runStartupWork() as Void {
  if ($.startupWorkDone) {
    return;
  }
  $.startupWorkDone = true;
  $.cancelAppTick(:startupWork);

  $.updateComplicationIfExists();
  $.requestGpsFix();
}

// Global functions rather than the app class's own, which the glance and
// background processes load too.

// A one-shot GPS fix every time the app starts, since the watch may have
// moved since the last one. Only in the app: in the glance, the process is
// closed before a fix arrives. The glance uses the watch's last known
// position instead (see updateLocationFromGlance).
function requestGpsFix() as Void {
  if ($.getUseLocation()) {
    Position.enableLocationEvents(
      Position.LOCATION_ONE_SHOT,
      new Lang.Method($, :onPosition)
    );
  }
}

// The GPS fix, which can come while the user is swiping.
function onPosition(info as Position.Info) as Void {
  if (info.position != null) {
    $.gpsPosition = info.position.toDegrees();
    $.runWhenIdle(new Lang.Method($, :useGpsPosition));
  }
}

// Fetches the location forecast again if the watch has moved about 1 km from
// where it's for.
function useGpsPosition() as Void {
  var position = $.gpsPosition;
  $.gpsPosition = null;
  if (position == null) {
    return;
  }
  $.storeOwnPosition([position[0], position[1], Time.now().value()]);
  var forecastPosition =
    Application.Storage.getValue($.LOCATION_FORECAST_POSITION_KEY) as Array?;
  if (!$.hasMovedFrom(forecastPosition, position, 0.01d)) {
    return;
  }

  var menu = $.forecastMenu;
  if (menu != null) {
    menu.refreshLocationForecast();
  } else {
    $.loadSimpleForecastForLocation(
      new Lang.Method($, :onLocationForecastReceived),
      true
    );
  }
}

function onLocationForecastReceived(
  responseCode as Number,
  data as WebRequestDelegateCallbackData
) as Void {
  if (responseCode == 200) {
    if ($.Debug) {
      $.log("Received location forecast from server.");
    }
    Ui.requestUpdate();
  }
}

// The body of skredvarselGarminApp.getInitialView. It's a global function,
// since the app class is also loaded in the glance and background processes,
// which have little memory and never show these views.
function getAppInitialView(
  app as skredvarselGarminApp
) as [Ui.Views] or [Ui.Views, Ui.InputDelegates] {
  // Here rather than in onStart, which also runs each time the glance comes
  // into view (see the comment there).
  $.resetStorageCacheIfRequired();
  $.ensureGlanceSection();
  // In case no view runs it after its first frame (see runStartupWork).
  $.scheduleAppTick(
    :startupWork,
    new Lang.Method($, :runStartupWork),
    2000,
    false
  );

  if ($.getHasSubscription() == false) {
    if ($.Debug) {
      $.log("No subscription detected.");
    }

    return [new SetupSubscriptionView(), new SetupSubscriptionViewDelegate()];
  }

  if ($.getUseLocation()) {
    $.storeOwnPosition($.getLastKnownPosition());
  }
  $.registerTemporalEvent();

  var initialViewAndDelegate = $.getInitialViewAndDelegate();

  if (initialViewAndDelegate[1] != null) {
    return initialViewAndDelegate;
  } else {
    return [initialViewAndDelegate[0]];
  }
}

(:background)
class skredvarselGarminApp extends Application.AppBase {
  function initialize() {
    AppBase.initialize();
  }

  // Kept empty: onStart also runs each time the glance comes into view, and
  // the glance's first frame holds up scrolling through the glances (each
  // Storage read takes 5-13 ms on a fenix 8). The stored data is checked
  // and the complication updated where the app (getAppInitialView) and the
  // background process (ServiceDelegate.onTemporalEvent) start instead.
  function onStart(state as Dictionary?) {}

  function getInitialView() as [Ui.Views] or [Ui.Views, Ui.InputDelegates] {
    return $.getAppInitialView(self);
  }

  // Kept short, since the glance's first frame holds up scrolling through
  // the glances. The background sync is registered by itself, when the app
  // starts and when the settings change instead, and the GPS is only used by
  // the app (see requestGpsFix).
  (:glance,:hasGlance)
  public function getGlanceView() {
    return [new GlanceView()];
  }

  // The settings were changed in the phone app (or the simulator). Forget
  // the cached values, and register or remove the background sync, which
  // the glance used to do every time it was shown.
  (:glance)
  function onSettingsChanged() as Void {
    $.enableBackgroundFetching = null;
    $.useLocation = null;
    $.useWatchLanguage = null;
    $.glanceNeedsReload = true;
    $.registerTemporalEvent();
    Ui.requestUpdate();
  }

  function getServiceDelegate() {
    return [new ServiceDelegate()];
  }

  // The background process has finished and stored something (fetchedData is
  // then true). Also called when the app or glance starts after such a run.
  (:glance)
  public function onBackgroundData(
    fetchedData as Application.PersistableType
  ) as Void {
    if ($.Debug) {
      $.log(
        Lang.format("Exited background job. Fetched data: $1$", [fetchedData])
      );
    }

    if (fetchedData == true) {
      $.glanceNeedsReload = true;
      Ui.requestUpdate();
    }
  }
}
