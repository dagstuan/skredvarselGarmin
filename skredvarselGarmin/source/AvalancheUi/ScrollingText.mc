import Toybox.Lang;

using Toybox.Graphics as Gfx;

module AvalancheUi {
  typedef ScrollingTextSettings as {
    :dc as Gfx.Dc,
    :text as String,
    :containerWidth as Numeric,
    :containerHeight as Numeric,
    :scrollSpeed as Numeric?,
    :xAlignment as TextElementsXAlignment?,
    :yAlignment as TextElementsYAlignment?,
    :font as Gfx.FontType,
    :color as Gfx.ColorValue?,
    :backgroundColor as Gfx.ColorValue?,
  };

  // One line of text. Scrolls sideways if it's wider than its container.
  // Longer texts are TextSections.
  public class ScrollingText {
    private const TICKS_AT_START_END = 20;

    private var _text as String;
    private var _containerWidth as Numeric;

    private var _font as Gfx.FontType;
    private var _fontHeight as Number;

    private var _color as Gfx.ColorValue;
    private var _backgroundColor as Gfx.ColorValue;

    private var _textXAlignment as TextElementsXAlignment;
    private var _textYOffset as Numeric = 0.0;

    private var _textOffset as Numeric = 0;
    private var _textWidth as Number;

    private var _ticksAtStart = 0;
    private var _ticksAtEnd = 0;

    private var _speed;

    // Null if there was no room for it: the text is then drawn directly.
    private var _bufferedBitmapText as Gfx.BufferedBitmap?;

    private var _isVisible as Boolean = false;

    public function initialize(settings as ScrollingTextSettings) {
      _text = settings[:text];
      _containerWidth = settings[:containerWidth];
      _font = settings[:font];
      _fontHeight = Gfx.getFontHeight(_font);

      _color = settings[:color] != null ? settings[:color] : Gfx.COLOR_WHITE;

      _speed = settings[:scrollSpeed] != null ? settings[:scrollSpeed] : 2;

      _backgroundColor =
        settings[:backgroundColor] != null
          ? settings[:backgroundColor]
          : Gfx.COLOR_TRANSPARENT;

      _textXAlignment =
        settings[:xAlignment] != null ? settings[:xAlignment] : X_ALIGN_CENTER;

      var containerHeight = settings[:containerHeight];
      var yAlignment =
        settings[:yAlignment] != null ? settings[:yAlignment] : Y_ALIGN_CENTER;
      if (yAlignment == Y_ALIGN_CENTER) {
        _textYOffset = containerHeight / 2.0 - _fontHeight / 2.0;
      } else if (yAlignment == Y_ALIGN_BOTTOM) {
        _textYOffset = containerHeight - _fontHeight;
      }

      _textWidth = settings[:dc].getTextWidthInPixels(_text, _font);
      setupBitmap();
    }

    private function setupBitmap() as Void {
      if (_textWidth < 1) {
        return;
      }
      _bufferedBitmapText = $.newPageBitmap({
        :width => _textWidth,
        :height => _fontHeight,
      });
      if (_bufferedBitmapText == null) {
        return;
      }
      var bufferedDc = _bufferedBitmapText.getDc();

      if (bufferedDc has :setAntiAlias) {
        bufferedDc.setAntiAlias(true);
      }

      bufferedDc.setColor(_color, _backgroundColor);
      bufferedDc.drawText(0, 0, _font, _text, Gfx.TEXT_JUSTIFY_LEFT);
    }

    public function onShow() as Void {
      _isVisible = true;
    }

    public function onHide() as Void {
      _isVisible = false;
    }

    // Whether the text is too wide, so it needs ticks while it's shown.
    public function isScrolling() as Boolean {
      return _textWidth > _containerWidth;
    }

    // Returns whether the text moved and needs drawing again: not while it
    // pauses at either end.
    public function onTick() as Boolean {
      if (!_isVisible || !isScrolling()) {
        return false;
      }

      if (_textOffset < _containerWidth - _textWidth) {
        _ticksAtEnd += 1;
        if (_ticksAtEnd <= TICKS_AT_START_END) {
          return false;
        }
        _textOffset = 0;
        _ticksAtEnd = 0;
        return true;
      }

      if (_textOffset == 0 && _ticksAtStart < TICKS_AT_START_END) {
        _ticksAtStart += 1;
        return false;
      }
      _ticksAtStart = 0;
      _textOffset -= _speed;
      return true;
    }

    public function reset() as Void {
      _textOffset = 0;
      _ticksAtStart = 0;
      _ticksAtEnd = 0;
    }

    public function getWidth() {
      return $.min(_textWidth, _containerWidth);
    }

    public function draw(dc as Gfx.Dc, x0 as Numeric, y0 as Numeric) as Void {
      var textY0 = y0 + _textYOffset;
      if (isScrolling()) {
        dc.setClip(x0, textY0, _containerWidth, _fontHeight);
        drawText(dc, x0 + _textOffset, textY0);
        dc.clearClip();
      } else {
        var xOffset =
          _textXAlignment == X_ALIGN_CENTER
            ? _containerWidth / 2 - _textWidth / 2
            : 0;
        drawText(dc, x0 + xOffset, textY0);
      }
    }

    private function drawText(
      dc as Gfx.Dc,
      x0 as Numeric,
      y0 as Numeric
    ) as Void {
      if (_bufferedBitmapText != null) {
        dc.drawBitmap(x0, y0, _bufferedBitmapText);
      } else {
        dc.setColor(_color, _backgroundColor);
        dc.drawText(x0, y0, _font, _text, Gfx.TEXT_JUSTIFY_LEFT);
      }
    }
  }
}
