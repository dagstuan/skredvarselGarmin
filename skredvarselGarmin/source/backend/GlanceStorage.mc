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
// Rewritten when the subscription or the selected regions change (see
// setHasSubscription and setSelectedRegionIdsInStorage), and updated with each
// fetched forecast it holds (see updateGlanceSection). Change the key if the
// format changes.
(:background)
const GLANCE_SECTION_KEY = "glance";

(:glance,:background)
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

(:glance,:background)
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
      ? $.toGlanceForecast($.getSimpleForecastForRegion(favoriteRegionId))
      : null,
    $.toGlanceForecast($.getSimpleForecastForLocation()),
    System.getDeviceSettings().screenWidth,
    Storage.getValue($.LOCATION_FORECAST_POSITION_KEY),
  ]);
}

// Puts a fetched forecast that was just stored under storageKey into the
// section, if the glance shows it. Takes it from the answer: writing the whole
// section reads five Storage values, two of them forecasts, and the list
// fetches one forecast per region.
(:background)
function updateGlanceSection(
  storageKey as String,
  forecast as WebRequestDelegateCallbackData,
  storedTime as Number
) as Void {
  var isLocation = storageKey.equals($.LOCATION_SIMPLE_FORECAST_KEY);
  if (!isLocation && storageKey.find($.SIMPLE_FORECAST_KEY_PREFIX) != 0) {
    // A detailed forecast.
    return;
  }

  var section = $.getGlanceSection();
  if (section == null || section.size() <= $.GLANCE_LOCATION_POSITION) {
    // Missing, or written before it held the position.
    $.writeGlanceSection();
    return;
  }

  var glanceForecast = [forecast, storedTime] as Array;
  if (isLocation) {
    section[$.GLANCE_LOCATION_FORECAST] = $.toGlanceForecast(glanceForecast);
    section[$.GLANCE_LOCATION_POSITION] = Storage.getValue(
      $.LOCATION_FORECAST_POSITION_KEY
    );
  } else {
    var favoriteRegionId = section[$.GLANCE_FAVORITE_REGION_ID] as String?;
    if (
      favoriteRegionId == null ||
      !storageKey.equals($.getSimpleForecastCacheKeyForRegion(favoriteRegionId))
    ) {
      return;
    }
    section[$.GLANCE_REGION_FORECAST] = $.toGlanceForecast(glanceForecast);
  }
  Storage.setValue(GLANCE_SECTION_KEY, section);
}

// A copy of a stored [forecast, storedTime] (a simple forecast, or a location
// forecast with its warnings) with only what the glance draws, and the validity
// times as seconds since the epoch. A copy, since the forecast list uses the
// same answer, with date strings.
(:background,:typecheck(false))
function toGlanceForecast(stored as Array?) as Array? {
  if (stored == null) {
    return null;
  }

  var forecast = stored[0];
  if (forecast instanceof Lang.Dictionary) {
    return [
      {
        "regionId" => forecast["regionId"],
        "warnings" => $.toGlanceWarnings(forecast["warnings"]),
      },
      stored[1],
    ];
  }
  return [$.toGlanceWarnings(forecast), stored[1]];
}

(:background,:typecheck(false))
function toGlanceWarnings(warnings as Array?) as Array {
  var copies = [];
  for (var i = 0; warnings != null && i < warnings.size(); i++) {
    var warning = warnings[i];
    var validity = warning["validity"];
    copies.add({
      "dangerLevel" => warning["dangerLevel"],
      "hasEmergency" => warning["hasEmergency"],
      "validity" => [
        $.parseDate(validity[0]).value(),
        $.parseDate(validity[1]).value(),
      ],
    });
  }
  return copies;
}

// Writes the section if it's missing: after the update that added it, or if
// writing it failed. Called where the app starts, and by the background process
// when it stored nothing, since the glance can't write it.
(:background)
function ensureGlanceSection() as Void {
  if ($.getGlanceSection() == null) {
    $.writeGlanceSection();
  }
}
