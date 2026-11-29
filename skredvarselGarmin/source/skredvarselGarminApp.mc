import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

using Toybox.WatchUi as Ui;
using Toybox.Background;
using Toybox.Time.Gregorian;
using Toybox.Time;
using Toybox.Position;
using Toybox.Timer;

// Starts the background fetch as soon as it may run: background runs must
// be at least 5 minutes apart. Replaces the regular sync until the next
// registerTemporalEvent, which onBackgroundData calls after the run.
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
  } catch (ex) {
    if ($.Debug) {
      $.log("Couldn't start the background fetch: " + ex.getErrorMessage());
    }
  }
}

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

  if ($.getEnableBackgroundFetching() == false) {
    if ($.Debug) {
      $.log("Background fetching disabled. Removing temporal event.");
    }

    Background.deleteTemporalEvent();
    return;
  }

  if ($.getHasSubscription() == false) {
    if ($.Debug) {
      $.log("No subscription detected. Removing temporal event.");
    }
    Background.deleteTemporalEvent();
    return;
  }

  var lastRunTime = Background.getLastTemporalEventTime();

  if (lastRunTime == null) {
    if ($.Debug) {
      $.log("Background refresh never done. Running immediately.");
    }

    var now = new Time.Moment(Time.now().value());
    Background.registerForTemporalEvent(now);
  } else {
    var today = Gregorian.info(Time.now(), Time.FORMAT_SHORT);

    var refreshIntervalSeconds =
      today.month > 5 && today.month < 12
        ? Gregorian.SECONDS_PER_HOUR * 12
        : Gregorian.SECONDS_PER_HOUR;

    var refreshInterval = new Time.Duration(refreshIntervalSeconds);
    var registeredEvent = Background.getTemporalEventRegisteredTime();
    if (
      registeredEvent == null ||
      registeredEvent.value() != refreshInterval.value()
    ) {
      if ($.Debug) {
        $.log(
          Lang.format("Registering temporal event in $1$ seconds", [
            refreshInterval.value(),
          ])
        );
      }

      Background.registerForTemporalEvent(refreshInterval);
    } else if ($.Debug) {
      $.log(
        Lang.format("Temporal event already registered in $1$ seconds", [
          refreshInterval.value(),
        ])
      );
    }
  }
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
var startupTimer as Timer.Timer?;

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
  if ($.startupTimer != null) {
    $.startupTimer.stop();
    $.startupTimer = null;
  }

  $.updateComplicationIfExists();
  var app = $.getApp();
  if (app has :requestGpsFix) {
    app.requestGpsFix();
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
  $.startupTimer = new Timer.Timer();
  $.startupTimer.start(new Lang.Method($, :runStartupWork), 2000, false);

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

  public function onReceive(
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

  // The GPS fix: fetches the location forecast again if the watch has moved
  // about 1 km from where it's for.
  function onPosition(info as Position.Info) as Void {
    if (info.position == null) {
      return;
    }
    var degrees = info.position.toDegrees();
    $.storeOwnPosition([degrees[0], degrees[1], Time.now().value()]);
    var forecastPosition =
      Application.Storage.getValue($.LOCATION_FORECAST_POSITION_KEY) as Array?;
    if (!$.hasMovedFrom(forecastPosition, degrees, 0.01d)) {
      return;
    }

    var menu = $.forecastMenu;
    if (menu != null) {
      menu.refreshLocationForecast();
    } else {
      $.loadSimpleForecastForLocation(method(:onReceive), false);
    }
  }

  // A one-shot GPS fix every time the app starts, since the watch may have
  // moved since the last one. Only in the app: in the glance, the process is
  // closed before a fix arrives. The glance uses the watch's last known
  // position instead (see updateLocationFromGlance).
  function requestGpsFix() as Void {
    if ($.getUseLocation()) {
      Position.enableLocationEvents(
        Position.LOCATION_ONE_SHOT,
        method(:onPosition)
      );
    }
  }

  function getInitialView() as [Ui.Views] or [Ui.Views, Ui.InputDelegates] {
    return $.getAppInitialView(self);
  }

  // Kept short, since the glance's first frame holds up scrolling through
  // the glances. The background sync is registered when the app starts,
  // after each background run and when the settings change instead, and
  // the GPS is only used by the app (see requestGpsFix).
  (:glance)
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

  // The background process has finished (fetchedData is true if it
  // reloaded anything). Also called when the app or glance starts after a
  // background run.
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

    $.registerTemporalEvent();
  }
}

function getApp() as skredvarselGarminApp {
  return Application.getApp() as skredvarselGarminApp;
}
