import Toybox.Lang;
import Toybox.System;

using Toybox.Time;
using Toybox.Time.Gregorian;

// ForecastType: 0 = simple, 1 = detailed
typedef ReloadDataQueueItem as [String, Numeric];

(:background)
class ServiceDelegate extends System.ServiceDelegate {
  // In the reload queue in place of a region id, for the location forecast.
  private const LOCATION_QUEUE_ID = "location";

  private var _reloadQueue as Array<[String, Numeric]> = [];
  private var _currentData as [String, Numeric]?;
  // Whether this run has stored anything new.
  private var _hasStored as Boolean = false;

  public function initialize() {
    ServiceDelegate.initialize();
  }

  public function onTemporalEvent() as Void {
    // Before anything writes to Storage. The app doesn't register the event on
    // these watches, but older versions did, and the simulator can start this
    // without it.
    if (!$.canStoreInBackground()) {
      if ($.Debug) {
        $.log("No background storage support. Removing temporal event.");
      }

      Background.deleteTemporalEvent();
      Background.exit(null);
      return;
    }

    // Here and at the app start rather than in onStart, which also runs
    // for the glance.
    $.resetStorageCacheIfRequired();

    if ($.Debug) {
      $.log(
        "Temporal event triggered. Reloading region data and updating complication."
      );
    }

    // Here, so the next run doesn't depend on the app or the glance being
    // opened after this one, and the glance doesn't have to register it.
    if (!$.scheduleBackgroundFetch(false)) {
      $.ensureGlanceSection();
      Background.exit(null);
      return;
    }

    if ($.canMakeWebRequest() == false) {
      if ($.Debug) {
        $.log("No connection available. Skipping reload.");
      }

      finish();
      return;
    }

    if ($.getUseLocation()) {
      if ($.Debug) {
        $.log(
          "Queueing location forecast reload for background update and/or glance update."
        );
      }

      _reloadQueue.add([LOCATION_QUEUE_ID, 0]);
    } else if ($.Debug) {
      $.log(
        "Not queueing location forecast reload for background update and/or glance update since location is disabled."
      );
    }

    var selectedRegionIds = $.getSelectedRegionIds();

    for (var i = 0; i < selectedRegionIds.size(); i++) {
      var regionId = selectedRegionIds[i];

      _reloadQueue.add([regionId, 0]);

      if (i < 2) {
        _reloadQueue.add([regionId, 1]);
      }
    }

    reloadNextRegion();
  }

  public function onReloadedRegion(
    responseCode as Number,
    data as WebRequestCallbackData
  ) as Void {
    if (responseCode == -403) {
      throw new SkredvarselGarminException(
        "Background reload request returned -403 OOM."
      );
    }

    if (responseCode == 200) {
      _hasStored = true;
      if (_currentData[0].equals(LOCATION_QUEUE_ID)) {
        var locationRegionId = (data as LocationAvalancheForecast)[
          "regionId"
        ].toString();

        if ($.Debug) {
          $.log(
            Lang.format(
              "Location forecast reloaded. Adding detailed forecast reload for region $1$.",
              [locationRegionId]
            )
          );
        }

        _reloadQueue.add([locationRegionId, 1]);
      }

      _currentData = null;
      reloadNextRegion();
    } else {
      finish();
    }
  }

  // Ends the run. The glance and app are only told when something was stored:
  // null leaves an earlier run's message for them in place.
  private function finish() as Void {
    if (!_hasStored) {
      // Otherwise it was written with the first forecast.
      $.ensureGlanceSection();
    }
    // Once, from the forecast just fetched. Also when nothing was: the stored
    // forecast may have another danger level today than at the last run.
    $.updateComplicationIfExists();
    Background.exit(_hasStored ? true : null);
  }

  protected function loadDetailedWarningsForRegion() {
    if ($.Debug) {
      $.log(
        Lang.format("Loading detailed forecast for $1$", [_currentData[0]])
      );
    }

    var language = $.getForecastLanguage();

    var now = $.getNow();
    var start = $.getBackgroundDetailedForecastStartDate(now);
    var regionId = _currentData[0];
    var end = $.getBackgroundDetailedForecastEndDate(now, regionId);

    var path = $.getDetailedWarningsPathForRegion(
      regionId,
      language,
      start,
      end,
      $.fetchSnowpackAndWeather()
    );
    var storageKey = $.getDetailedWarningsCacheKeyForRegion(regionId);

    $.makeApiRequest(
      path,
      storageKey,
      method(:onReloadedRegion),
      $.API_REQUEST_DIRECT
    );
  }

  // Requests the next forecast in the queue, or ends the run when it's empty.
  private function reloadNextRegion() as Void {
    while (_reloadQueue.size() > 0) {
      _currentData = _reloadQueue[0];
      _reloadQueue = _reloadQueue.slice(1, null);

      var regionId = _currentData[0];

      if (regionId.equals(LOCATION_QUEUE_ID)) {
        if (
          !$.loadSimpleForecastForLocation(method(:onReloadedRegion), false)
        ) {
          // The watch doesn't know where it is: go on with the regions.
          continue;
        }
      } else if (_currentData[1] == 1) {
        loadDetailedWarningsForRegion();
      } else {
        $.loadSimpleForecastForRegion(
          regionId.toString(),
          method(:onReloadedRegion),
          false
        );
      }
      return;
    }

    finish();
  }
}
