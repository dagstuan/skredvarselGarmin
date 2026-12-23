import Toybox.Lang;

using Toybox.Application.Storage;

const MAX_SELECTED_REGIONS = 10;

(:hasSelectedRegionLimitEnabled)
function hasSelectedRegionLimitEnabled() as Boolean {
  return true;
}

(:background)
function getSimpleForecastCacheKeyForRegion(regionId as String) {
  return $.SIMPLE_FORECAST_KEY_PREFIX + regionId;
}

(:background)
function getDetailedWarningsCacheKeyForRegion(regionId as String) {
  return $.DETAILED_FORECAST_KEY_PREFIX + regionId;
}

(:background,:noLimitedBackgroundMemory)
function isDetailedWarningsCacheKey(storageKey as String) as Boolean {
  return storageKey.find($.DETAILED_FORECAST_KEY_PREFIX) == 0;
}

(:background)
function getSelectedRegionIds() as Array<String> {
  var valueFromStorage =
    Storage.getValue($.SELECTED_REGION_IDS_KEY) as Array<String>?;

  return valueFromStorage != null ? valueFromStorage : new [0];
}

(:background)
function setSelectedRegionIdsInStorage(regionIds as Array<String>) {
  Storage.setValue($.SELECTED_REGION_IDS_KEY, regionIds);
  $.writeGlanceSection();
}

(:background)
function getFavoriteRegionId() as String? {
  var favoriteRegions = $.getSelectedRegionIds();

  if (favoriteRegions.size() > 0) {
    return favoriteRegions[0];
  }

  return null;
}

(:background)
function resetStorageCacheIfRequired() {
  var STORAGE_VERSION = 5;
  var storageVersion = Storage.getValue($.STORAGE_VERSION_KEY) as Number?;
  var cachedForecastsLanguage =
    Storage.getValue($.CACHED_STORAGE_LANGUAGE_KEY) as Number?;

  var forecastLanguageSetting = $.getForecastLanguage();

  if (
    storageVersion != STORAGE_VERSION ||
    cachedForecastsLanguage != forecastLanguageSetting
  ) {
    if ($.Debug) {
      $.log(
        Lang.format("Resetting storage cache. storageVersion in Storage: $1$", [
          storageVersion,
        ])
      );
    }

    var hasSubscription = $.getHasSubscription();
    var selectedRegionIds = $.getSelectedRegionIds();

    // Migrate old Abisko area (se_2) to the two new sub-areas (se_15, se_16)
    if (arrayContainsString(selectedRegionIds, "se_2")) {
      selectedRegionIds = removeStringFromArray(selectedRegionIds, "se_2");
      if (!arrayContainsString(selectedRegionIds, "se_15")) {
        selectedRegionIds.add("se_15");
      }
      if (!arrayContainsString(selectedRegionIds, "se_16")) {
        selectedRegionIds.add("se_16");
      }
    }

    try {
      Storage.clearValues();
    } catch (ex instanceof Lang.Exception) {
      if ($.Debug) {
        $.log("Failed to reset storage cache.");
        ex.printStackTrace();
      }
      throw ex;
    }
    setSelectedRegionIdsInStorage(selectedRegionIds);
    $.setHasSubscription(hasSubscription);
    Storage.setValue($.STORAGE_VERSION_KEY, STORAGE_VERSION);
    Storage.setValue($.CACHED_STORAGE_LANGUAGE_KEY, forecastLanguageSetting);
  }
}

public function toggleFavoriteRegion(regionId as String) as Void {
  var selectedRegionIds = self.getSelectedRegionIds();

  var regionIdsSize = selectedRegionIds.size();

  if (regionId.equals(selectedRegionIds[0])) {
    selectedRegionIds[0] = selectedRegionIds[1];
    selectedRegionIds[1] = regionId;
  } else {
    // Set as favorite.
    // Move element to beginning, shifting other elements.
    var index = -1;
    for (var i = 0; i < regionIdsSize; i++) {
      if (selectedRegionIds[i].equals(regionId)) {
        index = i;
        break;
      }
    }

    for (var i = index; i > 0; i--) {
      selectedRegionIds[i] = selectedRegionIds[i - 1];
    }

    selectedRegionIds[0] = regionId;
  }

  setSelectedRegionIdsInStorage(selectedRegionIds);
}

public function removeSelectedRegion(regionId as String) {
  var selectedRegionIds = getSelectedRegionIds();

  if (arrayContainsString(selectedRegionIds, regionId)) {
    var newRegionIds = removeStringFromArray(selectedRegionIds, regionId);
    setSelectedRegionIdsInStorage(newRegionIds);
    removeForecastDataForRegion(regionId);
  }
}

public function addSelectedRegion(regionId as String) {
  var selectedRegionIds = getSelectedRegionIds();

  if (arrayContainsString(selectedRegionIds, regionId)) {
    return true;
  }

  if (
    $ has :hasSelectedRegionLimitEnabled &&
    $.hasSelectedRegionLimitEnabled() &&
    selectedRegionIds.size() >= MAX_SELECTED_REGIONS
  ) {
    return false;
  }

  var newRegionIds = selectedRegionIds.add(regionId);
  setSelectedRegionIdsInStorage(newRegionIds);

  return true;
}

public function getMaxSelectedRegions() as Number {
  return MAX_SELECTED_REGIONS;
}

function removeForecastDataForRegion(regionId as String) {
  Storage.deleteValue(getSimpleForecastCacheKeyForRegion(regionId));
  var detailedKey = getDetailedWarningsCacheKeyForRegion(regionId);
  Storage.deleteValue(detailedKey);
  $.deleteDetailedWarningTexts(detailedKey);
}
