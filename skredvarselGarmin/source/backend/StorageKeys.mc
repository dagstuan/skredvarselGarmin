import Toybox.Lang;

// Keys of the values the app keeps in Application.Storage. The glance
// section has its own, GLANCE_SECTION_KEY.

(:background)
const HAS_SUBSCRIPTION_KEY = "hasSubscription";
(:background)
const SELECTED_REGION_IDS_KEY = "selectedRegionIds";

// The stored format's version and the forecast language it was stored in,
// see resetStorageCacheIfRequired.
(:background)
const STORAGE_VERSION_KEY = "storageVersion";
(:background)
const CACHED_STORAGE_LANGUAGE_KEY = "cachedStorageLanguage";

// Forecasts are stored under a prefix and the region id, see
// getSimpleForecastCacheKeyForRegion, and the location forecast under its
// own key.
(:background)
const SIMPLE_FORECAST_KEY_PREFIX = "simple_";
(:background)
const DETAILED_FORECAST_KEY_PREFIX = "detailed_";
(:background)
const LOCATION_SIMPLE_FORECAST_KEY = "location_simple_forecast";

// The position the location forecast was last asked for, and the one its
// stored answer is for.
(:background)
const LOCATION_REQUEST_POSITION_KEY = "location_request_position";
(:background)
const LOCATION_FORECAST_POSITION_KEY = "location_forecast_position";

// The watch's own position (a GPS fix or its last known position), and
// when it was found. See getLocation.
(:background)
const OWN_LOCATION_KEY = "own_location";
(:background)
const OWN_LOCATION_TIME_KEY = "own_location_time";

// The last position getLocation found from the weather or an activity, a
// fallback when there is none, and when it was stored.
(:background)
const LAST_LOCATION_KEY = "last_location";
(:background)
const LAST_LOCATION_TIME_KEY = "last_location_time";
