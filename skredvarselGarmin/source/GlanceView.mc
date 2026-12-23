using Toybox.Lang as Lang;
using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;

using AvalancheUi;

// Set when the glance must read its settings and the stored forecast again:
// when it's shown, and by onBackgroundData and onSettingsChanged.
(:glance)
var glanceNeedsReload as Lang.Boolean = true;

// The watch starts a new glance process every time the glance comes into
// view, and the time to its first frame holds up scrolling through the
// glances. So the glance reads Storage once (see GLANCE_SECTION_KEY), only
// when it's shown or something changed, and looks up everything it draws
// then. The watch can call onUpdate often while the glance is visible:
// devices with enough glance memory draw into a buffered bitmap once and
// then only copy it.
//
// Left out on the gpsmap66, which has no glances (see monkey.jungle).
(:glance,:hasGlance)
class GlanceView extends Ui.GlanceView {
  // Loaded by load(). Null if there is no forecast to show.
  private var _forecast as SimpleAvalancheForecast?;
  private var _regionId as Lang.String or Lang.Number or Null;
  private var _regionNames as [Lang.String, Lang.String]?;
  private var _isLocationForecast as Lang.Boolean = false;
  // Shown instead of the forecast.
  private var _appNameText as Lang.String?;

  (:useBufferedBitmapOnGlance)
  private var _bufferedBitmap as Gfx.BufferedBitmap?;
  (:useBufferedBitmapOnGlance)
  private var _bufferFailed as Lang.Boolean = false;

  private var _width as Lang.Number?;
  private var _height as Lang.Number?;

  function initialize() {
    GlanceView.initialize();
  }

  function onShow() {
    $.glanceNeedsReload = true;
  }

  function onLayout(dc as Gfx.Dc) {
    _width = dc.getWidth();
    _height = dc.getHeight();
  }

  function onUpdate(dc as Gfx.Dc) {
    if ($.glanceNeedsReload) {
      $.glanceNeedsReload = false;
      load();
      if (self has :clearBufferedBitmap) {
        clearBufferedBitmap();
      }
    }

    if (_forecast == null) {
      dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      dc.drawText(
        0,
        _height / 2,
        Gfx.FONT_GLANCE,
        _appNameText,
        Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER
      );
      return;
    }

    if (self has :drawTimelineBuffered) {
      drawTimelineBuffered(dc);
    } else {
      drawTimeline(dc);
    }
  }

  (:useBufferedBitmapOnGlance)
  function drawTimelineBuffered(dc as Gfx.Dc) {
    if (_bufferedBitmap == null && !_bufferFailed) {
      // The glance has little memory and some watches fail to allocate
      // the bitmap. Draw directly instead of crashing.
      try {
        _bufferedBitmap = $.newBufferedBitmap({
          :width => _width,
          :height => _height,
        });
        drawTimeline(_bufferedBitmap.getDc());
      } catch (e) {
        _bufferedBitmap = null;
        _bufferFailed = true;
      }
    }

    if (_bufferedBitmap != null) {
      dc.drawBitmap(0, 0, _bufferedBitmap);
    } else {
      drawTimeline(dc);
    }
  }

  function drawTimeline(dc as Gfx.Dc) {
    var regionNames = _regionNames as [Lang.String, Lang.String];
    AvalancheUi.drawForecastTimeline(dc, {
      :locX => 0,
      :locY => 0,
      :width => _width,
      :height => _height,
      :regionId => _regionId,
      :regionName => regionNames[0],
      :shortRegionName => regionNames[1],
      :forecast => _forecast,
      :isLocationForecast => _isLocationForecast,
    });
  }

  (:useBufferedBitmapOnGlance)
  function clearBufferedBitmap() {
    _bufferedBitmap = null;
  }

  function onHide() {
    _forecast = null;
    _regionNames = null;
    _appNameText = null;
    if (self has :clearBufferedBitmap) {
      clearBufferedBitmap();
    }
  }

  // Reads the settings and the glance section. Shows the forecast for the
  // location if useLocation is on, otherwise for the favorite region, and
  // the app name if there is none, the user has no subscription, background
  // fetching is off, or the forecast is too old.
  private function load() as Void {
    _forecast = null;
    _regionNames = null;

    var section = $.getEnableBackgroundFetching()
      ? $.getGlanceSection()
      : null;
    if (section != null && section[$.GLANCE_HAS_SUBSCRIPTION] == true) {
      $.deviceScreenWidth = section[$.GLANCE_SCREEN_WIDTH] as Lang.Number?;
      _isLocationForecast = $.getUseLocation();
      if (_isLocationForecast) {
        $.updateLocationFromGlance(section as Lang.Array);
      }
      var data =
        section[
          _isLocationForecast
            ? $.GLANCE_LOCATION_FORECAST
            : $.GLANCE_REGION_FORECAST
        ] as Lang.Array?;
      if (
        data != null &&
        $.getStorageDataAge(data) <= $.TIME_TO_SHOW_LOADING
      ) {
        if (_isLocationForecast) {
          var locationForecast = data[0] as LocationAvalancheForecast;
          _regionId = locationForecast["regionId"];
          _forecast = locationForecast["warnings"];
        } else {
          _regionId = section[$.GLANCE_FAVORITE_REGION_ID] as Lang.String?;
          _forecast = data[0] as SimpleAvalancheForecast;
        }
      }
    }

    if (_forecast != null && _regionId != null) {
      _regionNames = $.getRegionNames(_regionId);
      _appNameText = null;
    } else {
      _forecast = null;
      _appNameText = $.getOrLoadResourceString("Skredvarsel", :AppName);
    }
  }
}
