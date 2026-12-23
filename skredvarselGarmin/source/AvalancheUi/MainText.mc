import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.Math;

module AvalancheUi {
  typedef MainTextSettings as {
    :dc as Gfx.Dc,
    :text as String,
    :emergencyWarning as String?,
    :width as Numeric,
    :height as Numeric,
  };

  class MainText {
    private var _text as String;
    private var _hasEmergencyWarning as Boolean;
    private var _emergencyWarning as String?;
    private var _width as Numeric;
    private var _height as Numeric;
    private var _paddingTopBottom as Numeric;
    private var _paddingLeftRightEmergencyWarningText as Numeric;

    private var _font = Gfx.FONT_SYSTEM_XTINY;
    private var _fontHeight = Gfx.getFontHeight(_font);

    private var _emergencyWarningIconWidth as Numeric?;
    private var _emergencyWarningHeight as Numeric = 0.0;
    private var _emergencyWarningContentWidth as Numeric = 0.0;

    private var _emergencyWarningIcon as Ui.BitmapResource?;
    private var _emergencyWarningText as AvalancheUi.ScrollingText?;
    // A TextSection without a title, for the wrap cache and tiles: as one
    // tall bitmap like ScrollingText, the main text took 60-110 ms to build
    // on a fenix 8, before every slide to another day.
    private var _mainText as AvalancheUi.TextSection?;

    public function initialize(settings as MainTextSettings) {
      var dc = settings[:dc];
      _text = settings[:text];
      _emergencyWarning = settings[:emergencyWarning];
      _hasEmergencyWarning = _emergencyWarning != null;
      _width = settings[:width];
      _height = settings[:height];
      _paddingLeftRightEmergencyWarningText = _width * 0.02;
      _paddingTopBottom = _height * 0.05;

      setupBufferedBitmaps(dc);
    }

    public function onShow() as Void {
      if (_emergencyWarningText != null) {
        _emergencyWarningText.reset();
        _emergencyWarningText.onShow();
      }

      if (_mainText != null) {
        _mainText.onShow();
      }
    }

    public function onHide() as Void {
      if (_emergencyWarningText != null) {
        _emergencyWarningText.onHide();
      }

      if (_mainText != null) {
        _mainText.onHide();
      }
    }

    // See TextSection.trim.
    public function trim() as Void {
      if (_mainText != null) {
        _mainText.trim();
      }
    }

    // For dragging the main text on touch screens. Null if it doesn't
    // scroll, otherwise how far it is scrolled, from 0 at the top to 1 at the
    // bottom.
    public function getScrollPosition() as Float? {
      return _mainText != null ? _mainText.getScrollPosition() : null;
    }

    // Moves the main text by dy, and pauses its auto scroll for a while.
    public function dragBy(dy as Numeric) as Void {
      _mainText.dragBy(dy);
    }

    public function onTick() as Boolean {
      var moved =
        _emergencyWarningText != null && _emergencyWarningText.onTick();
      if (_mainText != null && _mainText.onTick()) {
        moved = true;
      }
      return moved;
    }

    public function isScrolling() as Boolean {
      return (
        (_emergencyWarningText != null &&
          _emergencyWarningText.isScrolling()) ||
        (_mainText != null && _mainText.isScrolling())
      );
    }

    private function setupBufferedBitmaps(dc as Gfx.Dc) {
      if (_hasEmergencyWarning) {
        _emergencyWarningIcon =
          Ui.loadResource($.Rez.Drawables.EmergencyWarningIcon) as
          Ui.BitmapResource;

        _emergencyWarningIconWidth = _emergencyWarningIcon.getWidth();

        var iconHeight = _emergencyWarningIcon.getHeight();
        if (_fontHeight > iconHeight) {
          _emergencyWarningHeight = _fontHeight;
        } else {
          _emergencyWarningHeight = iconHeight;
        }

        var textWidth = dc.getTextWidthInPixels(_emergencyWarning, _font);
        var textContainerWidth =
          _width -
          _emergencyWarningIconWidth -
          _paddingLeftRightEmergencyWarningText * 2;

        _emergencyWarningContentWidth =
          _emergencyWarningIconWidth +
          _paddingLeftRightEmergencyWarningText +
          textWidth;

        _emergencyWarningText = new ScrollingText({
          :dc => dc,
          :text => _emergencyWarning,
          :containerWidth => textContainerWidth,
          :containerHeight => _emergencyWarningHeight,
          :font => Gfx.FONT_XTINY,
          :color => Gfx.COLOR_BLACK,
          :backgroundColor => Gfx.COLOR_WHITE,
          :yAlignment => Y_ALIGN_CENTER,
          :xAlignment => X_ALIGN_LEFT,
        });
      }

      var containerHeight = _height - _paddingTopBottom * 2;
      if (_emergencyWarningHeight > 0) {
        containerHeight -= _emergencyWarningHeight + _paddingTopBottom;
      }

      _mainText = new TextSection({
        :dc => dc,
        :title => null,
        :parts => [{ :text => _text }],
        :width => _width,
        :height => containerHeight,
      });
    }

    public function draw(dc as Gfx.Dc, x0 as Numeric, y0 as Numeric) as Void {
      y0 += _paddingTopBottom;

      if (_hasEmergencyWarning) {
        var textX0 = x0;
        if (_emergencyWarningContentWidth < _width) {
          textX0 = x0 + (_width - _emergencyWarningContentWidth) / 2;
        }

        dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_WHITE);
        dc.fillRectangle(x0, y0, _width, _emergencyWarningHeight);

        dc.drawBitmap(textX0, y0, _emergencyWarningIcon);

        _emergencyWarningText.draw(
          dc,
          textX0 +
            _emergencyWarningIconWidth +
            _paddingLeftRightEmergencyWarningText,
          y0
        );

        y0 += _paddingTopBottom + _emergencyWarningHeight;
      }

      _mainText.draw(dc, x0, y0);
    }
  }
}
