import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.Math;
using AvalancheUi;

typedef DetailedForecastHeaderSettings as {
  :dc as Gfx.Dc,
  :regionName as String,
  :validityDate as String,
  :locX as Numeric,
  :locY as Numeric,
  :width as Numeric,
  :height as Numeric,
};

public class DetailedForecastHeader {
  private var _locX as Numeric;
  private var _locY as Numeric;
  private var _width as Numeric;
  private var _height as Numeric;

  private var _font = Gfx.FONT_XTINY;
  private var _fontHeight as Number = Gfx.getFontHeight(_font);

  private var _deviceScreenWidth as Numeric = $.getDeviceScreenWidth();
  private var _deviceScreenHeight as Numeric = $.getDeviceScreenHeight();

  // The date and the region name on black, if the name fits: usually the case,
  // and one bitmap to copy each frame instead of two.
  private var _bitmap as Gfx.BufferedBitmap?;
  private var _bitmapX0 as Numeric = 0;

  // Otherwise the date, and the name scrolling below it.
  private var _dateText as AvalancheUi.ScrollingText?;
  private var _regionNameText as AvalancheUi.ScrollingText?;
  private var _regionNameX0 as Numeric = 0;

  public function initialize(settings as DetailedForecastHeaderSettings) {
    _locX = settings[:locX];
    _locY = settings[:locY];
    _width = settings[:width];
    _height = settings[:height];

    setupBufferedBitmaps(
      settings[:dc],
      settings[:validityDate],
      settings[:regionName]
    );
  }

  public function onShow() as Void {
    if (_regionNameText != null) {
      _regionNameText.reset();
      _regionNameText.onShow();
    }
  }

  public function onHide() as Void {
    if (_regionNameText != null) {
      _regionNameText.onHide();
    }
  }

  // Whether the region name moved.
  public function onTick() as Boolean {
    return _regionNameText != null && _regionNameText.onTick();
  }

  public function isScrolling() as Boolean {
    return _regionNameText != null && _regionNameText.isScrolling();
  }

  private function isRoundScreen() as Boolean {
    return _deviceScreenWidth == _deviceScreenHeight;
  }

  private function getRegionNameWidth(regionNameY as Numeric) as Numeric {
    if (!isRoundScreen()) {
      return _width;
    }

    var radius = _deviceScreenWidth / 2.0;
    var distanceFromCenter = radius - regionNameY;
    var chordSquared =
      radius * radius - distanceFromCenter * distanceFromCenter;
    if (chordSquared <= 0) {
      return _width;
    }

    var chordWidth = 2.0 * Math.sqrt(chordSquared);
    if (chordWidth > _width) {
      chordWidth = _width;
    }

    return chordWidth;
  }

  private function setupBufferedBitmaps(
    dc as Gfx.Dc,
    validityDate as String,
    regionName as String
  ) {
    var totalHeight = _fontHeight * 2;
    var regionNameY = _locY + (_height - totalHeight) / 2 + _fontHeight;
    var regionNameWidth = getRegionNameWidth(regionNameY);

    var textWidth = dc.getTextWidthInPixels(regionName, _font);
    if (textWidth <= regionNameWidth) {
      var dateWidth = dc.getTextWidthInPixels(validityDate, _font);
      var bitmapWidth = $.max([textWidth, dateWidth]);
      _bitmap = $.newOpaquePageBitmap(bitmapWidth, totalHeight);
      if (_bitmap != null) {
        _bitmapX0 = _locX + (_width - bitmapWidth) / 2;
        var bitmapDc = _bitmap.getDc();
        bitmapDc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
        bitmapDc.drawText(
          bitmapWidth / 2,
          0,
          _font,
          validityDate,
          Gfx.TEXT_JUSTIFY_CENTER
        );
        bitmapDc.drawText(
          bitmapWidth / 2,
          _fontHeight,
          _font,
          regionName,
          Gfx.TEXT_JUSTIFY_CENTER
        );
        return;
      }
    }

    _dateText = new AvalancheUi.ScrollingText({
      :dc => dc,
      :text => validityDate,
      :containerWidth => _width,
      :containerHeight => _fontHeight,
      :font => _font,
    });
    _regionNameX0 = (_width - regionNameWidth) / 2.0;
    _regionNameText = new AvalancheUi.ScrollingText({
      :dc => dc,
      :text => regionName,
      :containerWidth => regionNameWidth,
      :containerHeight => _fontHeight,
      :font => _font,
    });
  }

  public function draw(dc as Gfx.Dc) {
    var totalHeight = _fontHeight * 2;
    var topY = _locY + (_height - totalHeight) / 2;

    if (_bitmap != null) {
      dc.drawBitmap(_bitmapX0, topY, _bitmap);
      return;
    }

    if (_dateText != null) {
      _dateText.draw(dc, _locX, topY);
    }
    if (_regionNameText != null) {
      _regionNameText.draw(dc, _regionNameX0, topY + _fontHeight);
    }
  }
}
