import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.Math;

module AvalancheUi {
  // [header, text]
  typedef TextSectionPart as [String, String];

  typedef TextSectionSettings as {
    :dc as Gfx.Dc,
    :title as String,
    :parts as Array<TextSectionPart>,
    :width as Numeric,
    :height as Numeric,
  };

  // Auto scrolling parts, each with a header and a text. The title is joined
  // with each header ("Fjellvær, i dag") to save space, and scrolls with the
  // text.
  //
  // Drawing the whole text every frame made dragging lag, but one buffered
  // bitmap for a long text, like ScrollingText uses, would be too large. So
  // the content is drawn in tiles as tall as the text area, each once, and
  // only the tiles around what's visible are kept. Watches without a
  // separate graphics memory pool, or where a tile can't be created, draw
  // the text directly.
  (:noLimitedBackgroundMemory)
  class TextSection {
    private const TICKS_AT_START_END = 20;
    private const SCROLL_SPEED = 2;
    // Auto scroll pause after the text is dragged on touch screens.
    private const TICKS_PAUSED_AFTER_DRAG = 30;

    private var _width as Numeric;
    private var _height as Numeric;

    private var _titleFont = Gfx.FONT_XTINY;
    private var _textFont = Gfx.FONT_SYSTEM_XTINY;

    // [header, fitted text, header height, text height]
    private var _parts as Array<[String, String, Number, Number]> = [];

    private var _titleLineHeight as Numeric;
    private var _partGap as Numeric;
    private var _contentHeight as Numeric = 0;

    private var _contentOffset as Numeric = 0;
    private var _ticksAtStart = 0;
    private var _ticksAtEnd = 0;
    private var _isVisible = false;
    private var _ticksPausedAfterDrag = 0;

    // Tile index -> the content from index * _tileHeight, _tileHeight tall:
    // the height of the text area in whole pixels.
    private var _tiles as Dictionary<Number, Gfx.BufferedBitmap> = {};
    private var _tileHeight as Number;
    private var _useTiles as Boolean = Gfx has :createBufferedBitmap;

    public function initialize(settings as TextSectionSettings) {
      var dc = settings[:dc];
      var height = settings[:height];

      _width = settings[:width];
      _height = height;
      _tileHeight = Math.ceil(height).toNumber();

      _titleLineHeight = Gfx.getFontHeight(_titleFont);
      _partGap = _titleLineHeight * 0.5;

      var parts = settings[:parts];
      for (var i = 0; i < parts.size(); i++) {
        var header = settings[:title] + ", " + parts[i][0].toLower();
        var headerHeight = _titleLineHeight;
        if (dc.getTextWidthInPixels(header, _titleFont) > _width) {
          // Too long for one line on narrow screens.
          header = settings[:title] + "\n" + parts[i][0];
          headerHeight = _titleLineHeight * 2;
        }

        var text = Gfx.fitTextToArea(
          parts[i][1],
          _textFont,
          _width,
          _height * 10,
          true
        );
        var textHeight = dc.getTextDimensions(text, _textFont)[1];
        _parts.add([header, text, headerHeight, textHeight]);

        if (i > 0) {
          _contentHeight += _partGap;
        }
        _contentHeight += headerHeight + textHeight;
      }
    }

    public function onShow() as Void {
      _contentOffset = 0;
      _ticksAtStart = 0;
      _ticksAtEnd = 0;
      _isVisible = true;
      _ticksPausedAfterDrag = 0;
    }

    public function onHide() as Void {
      _isVisible = false;
      _tiles = {};
    }

    public function onTick() as Void {
      if (!_isVisible || _contentHeight <= _height) {
        return;
      }

      if (_ticksPausedAfterDrag > 0) {
        _ticksPausedAfterDrag -= 1;
        return;
      }

      var atEnd = _contentOffset < _height - _contentHeight;
      if (atEnd) {
        _ticksAtEnd += 1;
      } else if (_contentOffset == 0 && _ticksAtStart < TICKS_AT_START_END) {
        _ticksAtStart += 1;
      } else {
        _ticksAtStart = 0;
        _contentOffset -= SCROLL_SPEED;
      }

      if (atEnd && _ticksAtEnd > TICKS_AT_START_END) {
        _contentOffset = 0;
        _ticksAtEnd = 0;
      }
    }

    // For dragging on touch screens. Null if the text doesn't scroll,
    // otherwise how far it is scrolled, from 0 at the top to 1 at the bottom.
    public function getScrollPosition() as Float? {
      if (_contentHeight <= _height) {
        return null;
      }
      return _contentOffset.toFloat() / (_height - _contentHeight);
    }

    // Moves the text by dy when dragged on touch screens, and pauses the
    // auto scroll for a while.
    public function dragBy(dy as Numeric) as Void {
      var minOffset = _height - _contentHeight;
      _contentOffset += dy;
      if (_contentOffset > 0) {
        _contentOffset = 0;
      } else if (_contentOffset < minOffset) {
        _contentOffset = minOffset;
      }

      _ticksAtStart = 0;
      _ticksAtEnd = 0;
      _ticksPausedAfterDrag = TICKS_PAUSED_AFTER_DRAG;
    }

    public function draw(dc as Gfx.Dc, x0 as Numeric, y0 as Numeric) as Void {
      // Skip drawing pages that are outside the screen.
      if (x0 >= dc.getWidth() || x0 + _width <= 0) {
        return;
      }

      var contentY0 =
        _contentHeight <= _height
          ? y0 + _height / 2 - _contentHeight / 2
          : y0 + _contentOffset;

      dc.setClip(x0, y0, _width, _height);
      if (!_useTiles || !drawTiles(dc, x0, contentY0, y0)) {
        drawParts(dc, x0, contentY0, y0, y0 + _height);
      }
      dc.clearClip();
    }

    // Draws the tiles visible in the text area, which starts at y0, with the
    // content starting at contentY0. Returns false if a tile couldn't be
    // created, and then stops using tiles.
    private function drawTiles(
      dc as Gfx.Dc,
      x0 as Numeric,
      contentY0 as Numeric,
      y0 as Numeric
    ) as Boolean {
      var numTiles = Math.ceil(
        _contentHeight / _tileHeight.toFloat()
      ).toNumber();
      var first = $.max([((y0 - contentY0) / _tileHeight).toNumber(), 0]);
      var last = $.min(
        ((y0 + _height - 1 - contentY0) / _tileHeight).toNumber(),
        numTiles - 1
      );

      // Keep the visible tiles and their neighbours, for dragging back.
      var keys = _tiles.keys();
      for (var i = 0; i < keys.size(); i++) {
        if (keys[i] < first - 1 || keys[i] > last + 1) {
          _tiles.remove(keys[i]);
        }
      }

      for (var i = first; i <= last; i++) {
        var tile = _tiles[i];
        if (tile == null) {
          tile = createTile(i);
          if (tile == null) {
            _useTiles = false;
            _tiles = {};
            return false;
          }
          _tiles[i] = tile;
        }
        dc.drawBitmap(x0, contentY0 + i * _tileHeight, tile);
      }
      return true;
    }

    private function createTile(index as Number) as Gfx.BufferedBitmap? {
      var tile = null;
      try {
        tile = $.newBufferedBitmap({
          :width => Math.ceil(_width).toNumber(),
          :height => _tileHeight,
        });
      } catch (ex) {
        return null;
      }
      if (tile == null) {
        return null;
      }

      var tileDc = tile.getDc();
      if (tileDc has :setAntiAlias) {
        tileDc.setAntiAlias(true);
      }
      drawParts(tileDc, 0, -index * _tileHeight, 0, _tileHeight);
      return tile;
    }

    // Draws the parts that are between y0 and y1, with the content starting
    // at contentY0.
    private function drawParts(
      dc as Gfx.Dc,
      x0 as Numeric,
      contentY0 as Numeric,
      y0 as Numeric,
      y1 as Numeric
    ) as Void {
      var centerX = x0 + _width / 2;
      var partY0 = contentY0;
      for (var i = 0; i < _parts.size(); i++) {
        var part = _parts[i];
        var partY1 = partY0 + part[2] + part[3];

        // Skip parts scrolled outside the content area.
        if (partY1 > y0 && partY0 < y1) {
          dc.setColor(Gfx.COLOR_LT_GRAY, Gfx.COLOR_TRANSPARENT);
          dc.drawText(
            centerX,
            partY0,
            _titleFont,
            part[0],
            Gfx.TEXT_JUSTIFY_CENTER
          );

          dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
          dc.drawText(
            centerX,
            partY0 + part[2],
            _textFont,
            part[1],
            Gfx.TEXT_JUSTIFY_CENTER
          );
        }

        partY0 = partY1 + _partGap;
      }
    }
  }
}
