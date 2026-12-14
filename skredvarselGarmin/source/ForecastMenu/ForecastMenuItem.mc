import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.System;
using Toybox.Time;

using AvalancheUi;

typedef ForecastMenuItemSettings as {
  :menu as ForecastMenu,
  :regionId as String?,
  :isLocationForecast as Boolean?,
};

// Shared by the items, loaded once.
var forecastMenuLoadingText as String?;
var forecastMenuWaitingForLocationText as String?;

// The size of an item's drawing area, from the first item drawn, so the menu
// can prepare items before they're shown (see ForecastMenuItem.prepare).
var forecastMenuItemSize as [Number, Number]?;

// One forecast in the list: the region's (or the location's) name and its
// danger levels over the coming days.
//
// The list was slow to open and scroll with many regions: each item read its
// forecast from Storage when created, again when its fetch was answered,
// and redrew its bitmap every time. Now an item reads Storage once, when it's
// first drawn or prepared, keeps the forecast in memory, takes fetch answers
// as they come, and redraws its bitmap only when the forecast changed.
public class ForecastMenuItem extends Ui.CustomMenuItem {
  // Re-read the stored location forecast at most this often while waiting
  // for it: it's stored by the app when a GPS fix arrives, not through this
  // item.
  private const LOCATION_RETRY_MS = 1000;

  private var _regionId as String;
  private var _isLocationForecast as Boolean;
  private var _menu as ForecastMenu;

  private var _isLoaded as Boolean = false;
  private var _lastLoadTime as Number = 0;
  private var _forecastData as SimpleForecastData?;
  // When the forecast was stored, in seconds since the epoch.
  private var _storedTime as Number?;

  private var _bufferedBitmap as Gfx.BufferedBitmap?;
  // Set at launch: the fetch starts after the list's first frame (see
  // ForecastMenu.onFirstFrame).
  private var _isFetchPending as Boolean = false;
  private var _refreshPending as Boolean = false;

  public function initialize(settings as ForecastMenuItemSettings) {
    if (settings[:regionId] == null && settings[:isLocationForecast] == null) {
      throw new SkredvarselGarminException(
        "No regionId provided for non-location ForecastMenuItem."
      );
    }

    _regionId = settings[:regionId];
    // Not given for region items.
    _isLocationForecast = settings[:isLocationForecast] == true;

    var menuItemId = _isLocationForecast ? "location-forecast" : _regionId;
    CustomMenuItem.initialize(menuItemId, {});

    _menu = settings[:menu];

    if ($.forecastMenuLoadingText == null) {
      $.forecastMenuLoadingText = $.getOrLoadResourceString(
        "Laster...",
        :Loading
      );
      $.forecastMenuWaitingForLocationText = $.getOrLoadResourceString(
        "Venter på posisjon...",
        :WaitingForLocation
      );
    }

    // The first time after launch it's fetched whatever its age, so the
    // stored forecast only needs reading to decide when it was fetched
    // already (items are created again when the regions change).
    var storageKey = getStorageKey();
    if ($.fetchedSinceLaunch.hasKey(storageKey)) {
      load();
    }
    if (
      $.shouldFetchForecast(storageKey, _forecastData != null ? getAge() : null)
    ) {
      if ($.Debug) {
        $.log(
          "Simple forecast for menu item not fetched since launch or stale. Reloading in background."
        );
      }
      if ($.startupWorkDone) {
        fetch();
      } else {
        _isFetchPending = true;
      }
    }
  }

  // Starts the fetch held back at launch.
  public function startPendingFetch() as Void {
    if (_isFetchPending) {
      _isFetchPending = false;
      fetch();
    }
  }

  private function getStorageKey() as String {
    return _isLocationForecast
      ? $.LOCATION_SIMPLE_FORECAST_KEY
      : $.getSimpleForecastCacheKeyForRegion(_regionId);
  }

  private function getAge() as Number {
    return Time.now().value() - (_storedTime as Number);
  }

  // Reads the stored forecast, once (and again later for the location while
  // there is none).
  private function load() as Void {
    if (_isLoaded) {
      return;
    }
    _isLoaded = true;
    _lastLoadTime = System.getTimer();

    var data = _isLocationForecast
      ? $.getSimpleForecastForLocation()
      : $.getSimpleForecastForRegion(_regionId);
    if (data != null) {
      _forecastData = data[0];
      _storedTime = data[1] as Number;
      _bufferedBitmap = null;
    }
  }

  // Reads the stored forecast and draws the bitmap, if not done yet, so the
  // item is quick to draw when scrolled to. False if it was done already.
  public function prepare() as Boolean {
    var size = $.forecastMenuItemSize;
    if (_bufferedBitmap != null || size == null) {
      return false;
    }
    load();
    if (!isShowingForecast()) {
      return false;
    }
    createBitmap(size[0], size[1]);
    return true;
  }

  // The forecast, for the menu's title and footer. Read from Storage if not
  // done yet.
  public function getForecast() as SimpleForecastData? {
    load();
    return _forecastData;
  }

  // When the forecast was stored, or null if it isn't read yet: the footer
  // shouldn't make every item read Storage.
  public function getStoredTime() as Number? {
    return _storedTime;
  }

  private function isShowingForecast() as Boolean {
    return _forecastData != null && getAge() < $.TIME_TO_SHOW_LOADING;
  }

  public function draw(dc as Gfx.Dc) as Void {
    if ($.forecastMenuItemSize == null) {
      $.forecastMenuItemSize = [dc.getWidth(), dc.getHeight()];
    }

    if (
      _isLocationForecast &&
      _forecastData == null &&
      System.getTimer() - _lastLoadTime > LOCATION_RETRY_MS
    ) {
      _isLoaded = false;
    }
    load();

    if (isShowingForecast()) {
      if (_bufferedBitmap == null) {
        createBitmap(dc.getWidth(), dc.getHeight());
      }
      dc.drawBitmap(0, 0, _bufferedBitmap);
    } else {
      dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
      dc.drawText(
        0,
        dc.getHeight() / 2,
        Gfx.FONT_GLANCE,
        _isLocationForecast && $.getLocation() == null
          ? $.forecastMenuWaitingForLocationText
          : $.forecastMenuLoadingText,
        Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER
      );
    }

    if (self has :drawFocusIndicator) {
      drawFocusIndicator(dc);
    }
    _menu.onItemDrawn();
  }

  (:gpsmap)
  function drawFocusIndicator(dc as Gfx.Dc) as Void {
    if (isFocused()) {
      dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
      dc.drawRectangle(0, 0, dc.getWidth() - 1, dc.getHeight() - 1);
    }
  }

  private function createBitmap(width as Number, height as Number) as Void {
    var screenWidth = $.getDeviceScreenWidth();
    var marginLeft = width == screenWidth ? screenWidth * 0.05 : 0;
    var marginRight =
      width == screenWidth ? screenWidth * 0.05 : screenWidth * 0.1;

    _bufferedBitmap = $.newBufferedBitmap({
      :width => width,
      :height => height,
    });
    var bufferedDc = _bufferedBitmap.getDc();

    var forecast = _isLocationForecast
      ? (_forecastData as LocationAvalancheForecast)["warnings"]
      : _forecastData;
    var regionId = getRegionId() as String;
    var regionNames = $.getCachedRegionNames(regionId);

    AvalancheUi.drawForecastTimeline(bufferedDc, {
      :locX => marginLeft,
      :locY => 0,
      :width => width - marginRight,
      :height => height,
      :regionId => regionId,
      :regionName => regionNames[0],
      :shortRegionName => regionNames[1],
      :forecast => forecast,
      :isLocationForecast => _isLocationForecast,
    });
  }

  private function fetch() as Void {
    if (_isLocationForecast) {
      $.loadSimpleForecastForLocation(method(:onReceive), true);
    } else {
      $.loadSimpleForecastForRegion(_regionId, method(:onReceive), true);
    }
  }

  // The answer holds the forecast just stored, so it's used as it is rather
  // than read from Storage again.
  public function onReceive(
    responseCode as Number,
    data as WebRequestDelegateCallbackData
  ) as Void {
    var wasRefresh = _refreshPending;
    _refreshPending = false;
    if (responseCode != 200 || data == null) {
      if (wasRefresh) {
        _menu.onRefreshDone();
      }
      return;
    }

    var changed = !$.isSameSimpleForecast(
      _forecastData,
      data as SimpleForecastData
    );
    _forecastData = data as SimpleForecastData;
    _storedTime = Time.now().value();
    _isLoaded = true;
    if (changed) {
      _bufferedBitmap = null;
    }
    _menu.onItemUpdated(self, changed);
    if (wasRefresh) {
      _menu.onRefreshDone();
    }
  }

  // Fetches the forecast again, from the list's "Oppdater varsler".
  public function refresh() as Void {
    _refreshPending = true;
    fetch();
  }

  public function getRegionId() as String? {
    if (_isLocationForecast) {
      return _forecastData != null
        ? (_forecastData as LocationAvalancheForecast)["regionId"]
        : null;
    }

    return _regionId;
  }

  public function isLocationForecast() as Boolean {
    return _isLocationForecast;
  }
}
