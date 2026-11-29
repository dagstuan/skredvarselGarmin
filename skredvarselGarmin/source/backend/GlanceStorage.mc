import Toybox.Lang;
import Toybox.System;

using Toybox.Application.Storage;

// Everything the glance needs, in one Storage value, so the glance reads
// Storage once. The watch starts a new glance process every time the glance
// comes into view, and each Storage read takes 5-13 ms on a fenix 8, which
// holds up scrolling through the glances.
//
// [hasSubscription, favorite region id, the favorite region's stored simple
// forecast, the stored location forecast, the screen width]. The forecasts
// are stored as [forecast, storedTime], like under their own keys, but with
// the validity times as seconds since the epoch: parsing the date strings
// took ~15 ms of the glance's first frame on a fenix 8. Both forecasts are
// kept, so the glance can follow the useLocation setting without the section
// being rewritten (the glance process can't write Storage). The screen width
// chooses the location icon's size, and System.getDeviceSettings takes
// ~5 ms.
//
// Rewritten by every change to what it holds: see setHasSubscription,
// setSelectedRegionIdsInStorage and WebRequestDelegate.onReceive. Change the
// key if the format changes.
(:background)
const GLANCE_SECTION_KEY = "glance";

(:glance)
enum GlanceSection {
  GLANCE_HAS_SUBSCRIPTION = 0,
  GLANCE_FAVORITE_REGION_ID = 1,
  GLANCE_REGION_FORECAST = 2,
  GLANCE_LOCATION_FORECAST = 3,
  GLANCE_SCREEN_WIDTH = 4,
  // [lat, lon] the location forecast is for. Missing in sections written
  // before it was added.
  GLANCE_LOCATION_POSITION = 5,
}

(:glance)
function getGlanceSection() as Array? {
  return Storage.getValue(GLANCE_SECTION_KEY) as Array?;
}

(:background)
function writeGlanceSection() as Void {
  var favoriteRegionId = $.getFavoriteRegionId();
  Storage.setValue(GLANCE_SECTION_KEY, [
    $.getHasSubscription(),
    favoriteRegionId,
    favoriteRegionId != null
      ? $.withEpochValidity($.getSimpleForecastForRegion(favoriteRegionId))
      : null,
    $.withEpochValidity($.getSimpleForecastForLocation()),
    System.getDeviceSettings().screenWidth,
    Storage.getValue($.LOCATION_FORECAST_POSITION_KEY),
  ]);
}

// A stored [forecast, storedTime] (a simple forecast, or a location forecast
// with its warnings), with each warning's validity date strings replaced by
// seconds since the epoch.
(:background,:typecheck(false))
function withEpochValidity(stored as Array?) as Array? {
  if (stored == null) {
    return null;
  }

  var forecast = stored[0];
  var warnings =
    forecast instanceof Lang.Dictionary ? forecast["warnings"] : forecast;
  if (warnings instanceof Lang.Array) {
    for (var i = 0; i < warnings.size(); i++) {
      var validity = warnings[i]["validity"];
      if (
        validity instanceof Lang.Array &&
        validity.size() >= 2 &&
        validity[0] instanceof Lang.String
      ) {
        warnings[i]["validity"] = [
          $.parseDate(validity[0]).value(),
          $.parseDate(validity[1]).value(),
        ];
      }
    }
  }
  return stored;
}

// Whether a forecast stored under this key is shown in the glance.
(:background)
function isGlanceForecastKey(storageKey as String) as Boolean {
  if (storageKey.equals($.LOCATION_SIMPLE_FORECAST_KEY)) {
    return true;
  }

  var favoriteRegionId = $.getFavoriteRegionId();
  return (
    favoriteRegionId != null &&
    storageKey.equals($.getSimpleForecastCacheKeyForRegion(favoriteRegionId))
  );
}

// Writes the section if it's missing: after the update that added it, or if
// writing it failed. Called where the app and the background process start,
// since the glance can't write it.
(:background)
function ensureGlanceSection() as Void {
  if (Storage.getValue(GLANCE_SECTION_KEY) == null) {
    $.writeGlanceSection();
  }
}
