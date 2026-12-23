using Toybox.Activity;
using Toybox.Lang;

using Toybox.Application.Storage;
using Toybox.Application.Properties;
using Toybox.Time;
using Toybox.System;
using Toybox.Position;

(:background)
var useLocation as Lang.Boolean?;

(:background)
function getUseLocation() as Lang.Boolean {
  if ($.useLocation == null) {
    $.useLocation = Properties.getValue("useLocation") as Lang.Boolean;
  }

  return $.useLocation;
}

// The position getLocation last chose, and when (System.getTimer), so it
// doesn't ask the watch's weather and write Storage again within a minute:
// at app start it's needed twice, and took about 40 ms each time on a
// fenix 8. Cleared when the watch's own position is stored.
(:background)
var cachedLocation as [ Lang.Double, Lang.Double ]?;
(:background)
var cachedLocationTimer as Lang.Number = 0;
(:background)
const LOCATION_REUSE_MS = 60000;

// The watch's own position (a GPS fix, or the watch's last known position,
// see storeOwnPosition) is used unless Garmin Weather's observation is more
// than this much newer. The weather's position is a nearby weather station's
// where the phone was when the weather was last updated.
(:background)
const WEATHER_PREFERRED_AFTER = 30 * 60;

// The watch's location in degrees: the newest of its own position and Garmin
// Weather's observation position (see WEATHER_PREFERRED_AFTER), then the last
// activity's, then the last stored location. Works in the background, which
// can't ask for a position itself: the app and glance store it.
(:background)
function getLocation() as [ Lang.Double, Lang.Double ]? {
  var cached = $.cachedLocation;
  if (
    cached != null &&
    System.getTimer() - $.cachedLocationTimer < LOCATION_REUSE_MS
  ) {
    return cached;
  }

  var location = $.findLocation();
  $.cachedLocation = location;
  $.cachedLocationTimer = System.getTimer();
  return location;
}

(:background)
function findLocation() as [ Lang.Double, Lang.Double ]? {
  var ownTime = Storage.getValue($.OWN_LOCATION_TIME_KEY) as Lang.Number?;
  var ownLocation =
    ownTime != null
      ? Storage.getValue($.OWN_LOCATION_KEY) as [ Lang.Double, Lang.Double ]?
      : null;

  // Get Location from Garmin Weather
  if (Toybox has :Weather) {
    try {
      var w = Toybox.Weather.getCurrentConditions();
      if (w != null && w.observationLocationPosition != null) {
        var weatherTime =
          w.observationTime != null ? w.observationTime.value() : null;
        if (
          ownLocation != null &&
          (weatherTime == null ||
            weatherTime - (ownTime as Lang.Number) < WEATHER_PREFERRED_AFTER)
        ) {
          if ($.Debug) {
            $.log("Location obtained from the watch's own position");
          }
          return ownLocation;
        }

        if ($.Debug) {
          $.log("Location obtained from Weather");
        }

        var loc = w.observationLocationPosition.toDegrees();
        if ($.Debug) {
          $.log(Lang.format("Observed location: $1$, $2$", [loc[0], loc[1]]));
        }
        saveLocation(loc);
        return loc;
      }
    } catch (ex) {
      if ($.Debug) {
        $.log("Failed getting location from Weather: " + ex);
      }
    }
  }

  if (ownLocation != null) {
    return ownLocation;
  }

  // Get Location from Activity
  var lastActivity = Activity.getActivityInfo();
  // Never null according to the documentation, but checked in any case.
  if (lastActivity instanceof Activity.Info) {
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
  return Storage.getValue($.LAST_LOCATION_KEY) as [ Lang.Double, Lang.Double ];
}

// The watch's last known position, from anything that found one (an
// activity, another app, an earlier GPS fix), and when it was found, in
// seconds since the epoch. Answers at once, unlike asking for a GPS fix.
// Null if there is none.
(:glance)
function getLastKnownPosition() as [ Lang.Double, Lang.Double, Lang.Number ]? {
  var info = Position.getInfo();
  // Never null according to the documentation, but checked in any case.
  if (
    !(info instanceof Position.Info) ||
    info.position == null ||
    info.when == null ||
    info.accuracy == Position.QUALITY_NOT_AVAILABLE
  ) {
    return null;
  }

  var loc = info.position.toDegrees();
  var lat = loc[0];
  var lon = loc[1];
  if ((lat == 0.0d && lon == 0.0d) || lat.abs() > 90 || lon.abs() > 180) {
    return null;
  }
  return [lat, lon, info.when.value()];
}

// Stores position ([lat, lon, seconds since the epoch]) as the watch's own
// position, if it's newer than the stored one. True if it was stored.
(:glance)
function storeOwnPosition(
  position as [ Lang.Double, Lang.Double, Lang.Number ]?
) as Lang.Boolean {
  if (position == null) {
    return false;
  }
  var storedTime = Storage.getValue($.OWN_LOCATION_TIME_KEY) as Lang.Number?;
  if (storedTime != null && position[2] <= storedTime) {
    return false;
  }
  try {
    Storage.setValue($.OWN_LOCATION_KEY, [position[0], position[1]]);
    Storage.setValue($.OWN_LOCATION_TIME_KEY, position[2]);
  } catch (ex) {
    return false;
  }
  $.cachedLocation = null;
  return true;
}

// Whether location ([lat, lon, ...]) is more than limit degrees from where
// the stored location forecast is for. True if that isn't known.
(:glance)
function hasMovedFrom(
  forecastPosition as Lang.Array?,
  location as Lang.Array,
  limit as Lang.Double
) as Lang.Boolean {
  return (
    forecastPosition == null ||
    ((location[0] as Lang.Double) - (forecastPosition[0] as Lang.Double))
      .abs() > limit ||
    ((location[1] as Lang.Double) - (forecastPosition[1] as Lang.Double))
      .abs() > limit
  );
}

// How far, in degrees (about 2 km), the watch must have moved from where the
// location forecast is for before the glance starts the background fetch:
// the background also fetches the regions' forecasts, and avalanche regions
// are tens of kilometres across.
(:glance)
const GLANCE_MOVED_LIMIT = 0.02d;

// When the glance is shown with the location forecast (section is the
// glance section). If the watch's last known position is newer than the
// location forecast and has moved from where it's for, stores it and starts
// the background fetch, so the glance soon shows the forecast for where the
// watch is. The glance can't fetch itself.
(:glance)
function updateLocationFromGlance(section as Lang.Array) as Void {
  var data = section[$.GLANCE_LOCATION_FORECAST] as Lang.Array?;
  var position = $.getLastKnownPosition();
  if (
    position == null ||
    data == null ||
    section.size() <= $.GLANCE_LOCATION_POSITION ||
    position[2] <= (data[1] as Lang.Number) ||
    !$.hasMovedFrom(
      section[$.GLANCE_LOCATION_POSITION] as Lang.Array?,
      position,
      GLANCE_MOVED_LIMIT
    )
  ) {
    return;
  }

  if ($.storeOwnPosition(position)) {
    $.requestBackgroundFetchNow();
  }
}

(:background)
function getLastLocationTime() as Lang.Number {
  var value = Storage.getValue($.LAST_LOCATION_TIME_KEY) as Lang.Number?;

  return value != null ? value : 0;
}

(:background)
function saveLocation(loc as [ Lang.Double, Lang.Double ]) {
  try {
    Storage.setValue($.LAST_LOCATION_KEY, loc);
    Storage.setValue($.LAST_LOCATION_TIME_KEY, Time.now().value());
  } catch (ex) {}
}
