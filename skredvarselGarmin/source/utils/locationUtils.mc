using Toybox.Activity;
using Toybox.Weather;
using Toybox.Lang;

using Toybox.Application.Storage;
using Toybox.Application.Properties;
using Toybox.Time;
using Toybox.System;

(:background)
var useLocation as Lang.Boolean?;

(:background)
function getUseLocation() as Lang.Boolean {
  if ($.useLocation == null) {
    $.useLocation = Properties.getValue("useLocation") as Lang.Boolean;
  }

  return $.useLocation;
}

// The last position from the watch's weather, and when (System.getTimer), so
// getLocation doesn't ask the watch and write Storage again within a minute:
// at app start it's needed twice, and took about 40 ms each time on a
// fenix 8.
(:background)
var weatherLocation as [ Lang.Double, Lang.Double ]?;
(:background)
var weatherLocationTimer as Lang.Number = 0;
(:background)
const WEATHER_LOCATION_REUSE_MS = 60000;

(:background)
function getLocation() as [ Lang.Double, Lang.Double ]? {
  var cached = $.weatherLocation;
  if (
    cached != null &&
    System.getTimer() - $.weatherLocationTimer < WEATHER_LOCATION_REUSE_MS
  ) {
    return cached;
  }

  // Get Location from Garmin Weather
  if (Toybox has :Weather) {
    try {
      var w = Weather.getCurrentConditions();
      if (w != null && w.observationLocationPosition != null) {
        if ($.Debug) {
          $.log("Location obtained from Weather");
        }

        var loc = w.observationLocationPosition.toDegrees();
        if ($.Debug) {
          $.log(Lang.format("Observed location: $1$, $2$", [loc[0], loc[1]]));
        }
        saveLocation(loc);
        $.weatherLocation = loc;
        $.weatherLocationTimer = System.getTimer();
        return loc;
      }
    } catch (ex) {
      if ($.Debug) {
        $.log("Failed getting location from Weather: " + ex);
      }
    }
  }

  // Get Location from Activity
  var lastActivity = Activity.getActivityInfo();
  if (lastActivity != null) {
    var lastLocationTime = $.getLastLocationTime();

    if (
      lastActivity.currentLocation != null &&
      lastActivity.startTime != null &&
      lastActivity.startTime.compare(new Time.Moment(lastLocationTime)) > 0
    ) {
      if ($.Debug) {
        $.log("Location obtained from Activity");
      }

      var loc = lastActivity.currentLocation.toDegrees();
      saveLocation(loc);
      return loc;
    }
  }

  if ($.Debug) {
    $.log("Location obtained from Storage.");
  }
  // Get last known Location
  return Storage.getValue("last_location") as [ Lang.Double, Lang.Double ];
}

(:background)
function getLastLocationTime() as Lang.Number {
  var value = Storage.getValue("last_location_time") as Lang.Number?;

  return value != null ? value : 0;
}

(:background)
function saveLocation(loc as [ Lang.Double, Lang.Double ]) {
  try {
    Storage.setValue("last_location", loc);
    Storage.setValue("last_location_time", Time.now().value());
  } catch (ex) {}
}
