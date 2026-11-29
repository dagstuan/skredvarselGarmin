import Toybox.Application;
import Toybox.Lang;
import Toybox.System;

using Toybox.WatchUi as Ui;
using Toybox.Background;
using Toybox.Time.Gregorian;
using Toybox.Time;
using Toybox.Position;
using Toybox.Timer;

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
  if (app has :fetchPositionIfStale) {
    app.fetchPositionIfStale();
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

  function onPosition(info as Position.Info) as Void {
    var degrees = info.position.toDegrees();
    $.saveLocation(degrees);
    $.loadSimpleForecastForLocation(method(:onReceive), false);
  }

  // Only in the app: in the glance, the process is closed before a fix
  // arrives, so it only cost time on every glance (Værvarsel measured
  // 12 ms). Without the app, the background sync uses the watch's weather
  // location or an activity's (see getLocation).
  function fetchPositionIfStale() {
    if ($.getUseLocation()) {
      var location = $.getLocation();
      var lastLocationTime = $.getLastLocationTime();

      var dataAge = Time.now().compare(new Time.Moment(lastLocationTime));
      if (
        location == null ||
        lastLocationTime == null ||
        dataAge > $.TIME_TO_CONSIDER_DATA_STALE
      ) {
        if ($.Debug) {
          $.log("Location is stale. Fetching new location.");
        }

        Position.enableLocationEvents(
          Position.LOCATION_ONE_SHOT,
          method(:onPosition)
        );
      }
    }
  }

  function getInitialView() as [Ui.Views] or [Ui.Views, Ui.InputDelegates] {
    return $.getAppInitialView(self);
  }

  // Kept short, since the glance's first frame holds up scrolling through
  // the glances. The background sync is registered when the app starts,
  // after each background run and when the settings change instead, and
  // the GPS is only used by the app (see fetchPositionIfStale).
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
