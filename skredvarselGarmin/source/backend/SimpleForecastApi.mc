import Toybox.Lang;

using Toybox.Time as Time;
using Toybox.Application.Storage;

// Returns [forecast, storedTime] array
(:background)
public function getSimpleForecastForRegion(regionId as String) as Array? {
  var storageKey = $.getSimpleForecastCacheKeyForRegion(regionId);

  return Storage.getValue(storageKey) as Array?;
}

(:background)
function getSimpleWarningsPathForRegion(
  regionId as String,
  language as Number,
  formattedStartDate as String,
  formattedEndDate as String
) as String {
  if ($.isSwedishRegion(regionId)) {
    return (
      "/se/simpleWarningsByRegion/" +
      $.getSwedishNumericRegionId(regionId) +
      "/" +
      formattedStartDate +
      "/" +
      formattedEndDate
    );
  }

  return (
    "/simpleWarningsByRegion/" +
    regionId +
    "/" +
    language +
    "/" +
    formattedStartDate +
    "/" +
    formattedEndDate
  );
}

(:background)
public function loadSimpleForecastForRegion(
  regionId as String?,
  callback as WebRequestDelegateCallback,
  useQueue as Boolean
) {
  if ($.Debug) {
    $.log(Lang.format("Loading simple forecast for $1$", [regionId]));
  }

  var language = $.getForecastLanguage();

  var now = $.getNow();
  var start = $.getFormattedDateForApiCall($.subtractDays(now, 2));
  var end = $.getForecastEndDateForApiCall(now, regionId);

  var path = $.getSimpleWarningsPathForRegion(regionId, language, start, end);
  var storageKey = $.getSimpleForecastCacheKeyForRegion(regionId);

  $.makeApiRequest(
    path,
    storageKey,
    callback,
    useQueue ? $.API_REQUEST_QUEUED : $.API_REQUEST_DIRECT
  );
}

(:background)
function getSimpleWarningsPathForLocation(
  latitude as Double,
  longitude as Double,
  language as Number,
  formattedStartDate as String,
  formattedEndDate as String
) as String {
  return (
    "/simpleWarningsByLocation/" +
    latitude +
    "/" +
    longitude +
    "/" +
    language +
    "/" +
    formattedStartDate +
    "/" +
    formattedEndDate +
    "?includeSwedishAreas=true"
  );
}

// Returns [forecast, storedTime] array
(:background)
public function getSimpleForecastForLocation() as Array? {
  return Storage.getValue($.LOCATION_SIMPLE_FORECAST_KEY) as Array?;
}

// False if there's no location to fetch it for: callback is then never called.
(:background)
public function loadSimpleForecastForLocation(
  callback as WebRequestDelegateCallback,
  useQueue as Boolean
) as Boolean {
  if ($.Debug) {
    $.log("Loading simple forecast for location..");
  }

  var location = $.getLocation();

  if (location == null) {
    if ($.Debug) {
      $.log("No location available. Not reloading location warning.");
    }
    return false;
  }

  // Becomes the position the location forecast is for when the answer
  // arrives (see WebRequestDelegate.onReceive).
  Storage.setValue($.LOCATION_REQUEST_POSITION_KEY, location);

  var now = $.getNow();

  $.makeApiRequest(
    $.getSimpleWarningsPathForLocation(
      location[0],
      location[1],
      $.getForecastLanguage(),
      $.getFormattedDateForApiCall($.subtractDays(now, 2)),
      $.getFormattedDateForApiCall($.addDays(now, 2))
    ),
    $.LOCATION_SIMPLE_FORECAST_KEY,
    callback,
    useQueue ? $.API_REQUEST_QUEUED : $.API_REQUEST_DIRECT
  );
  return true;
}
