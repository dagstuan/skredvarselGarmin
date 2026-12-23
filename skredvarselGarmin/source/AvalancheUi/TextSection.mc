import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.Math;

// The last few texts wrapped by getWrappedLines, so pages built again (after
// a refresh, or going back to a day) don't wrap them again.
const WRAPPED_TEXT_CACHE_SIZE = 8;
var wrappedTextCache as Dictionary<String, Array<String> > = {};
var wrappedTextCacheKeys as Array<String> = [];

// text wrapped to width in font, as lines.
function getWrappedLines(
  dc as Gfx.Dc,
  text as String,
  font as Gfx.FontType,
  width as Numeric
) as Array<String> {
  var key = font + "|" + width + "|" + text;
  var lines = $.wrappedTextCache[key];
  if (lines != null) {
    return lines;
  }

  lines = $.wrapText(dc, text, font, width);
  if ($.wrappedTextCacheKeys.size() >= WRAPPED_TEXT_CACHE_SIZE) {
    $.wrappedTextCache.remove($.wrappedTextCacheKeys[0]);
    $.wrappedTextCacheKeys = $.wrappedTextCacheKeys.slice(1, null);
  }
  $.wrappedTextCache[key] = lines;
  $.wrappedTextCacheKeys.add(key);
  return lines;
}

// Font -> the widths of characters, indexed by character code, measured
// when first needed. Covers Latin-1 and Latin Extended-A and B (æøå, Swedish
// and Sami letters); other characters are measured every time.
const CHAR_WIDTH_TABLE_SIZE = 0x250;
var charWidthTables as Dictionary<Gfx.FontType, Array<Number?> > = {};

// text wrapped to width in font, as lines: greedily at spaces and newlines,
// and inside words too long for a line. Graphics.fitTextToArea took about
// 0.25 ms per character on a fenix 8, 200 ms for a long mountain weather
// text, so lines are measured here by adding up the widths of their
// characters, each measured once. The loop does as little as possible per
// character: function calls and dictionary lookups are slow in Monkey C.
function wrapText(
  dc as Gfx.Dc,
  text as String,
  font as Gfx.FontType,
  width as Numeric
) as Array<String> {
  var widths = $.charWidthTables[font];
  if (widths == null) {
    widths = new [CHAR_WIDTH_TABLE_SIZE] as Array<Number?>;
    $.charWidthTables[font] = widths;
  }
  var maxWidth = width.toNumber();

  var lines = [] as Array<String>;
  var chars = text.toCharArray();
  var numChars = chars.size();

  var lineStart = 0;
  var lineWidth = 0;
  // The last space on the line, and the line's width up to and including
  // it.
  var lastSpace = -1;
  var widthThroughLastSpace = 0;

  for (var i = 0; i < numChars; i++) {
    var c = chars[i];
    var code = c.toNumber();
    if (code == 10) {
      // Newline.
      lines.add(text.substring(lineStart, i) as String);
      lineStart = i + 1;
      lineWidth = 0;
      lastSpace = -1;
      continue;
    }

    var charWidth = code < CHAR_WIDTH_TABLE_SIZE ? widths[code] : null;
    if (charWidth == null) {
      charWidth = dc.getTextWidthInPixels(c.toString(), font);
      if (code < CHAR_WIDTH_TABLE_SIZE) {
        widths[code] = charWidth;
      }
    }
    lineWidth += charWidth;

    if (code == 32) {
      // Space.
      lastSpace = i;
      widthThroughLastSpace = lineWidth;
    } else if (lineWidth > maxWidth) {
      if (lastSpace >= lineStart) {
        // Break at the last space: the rest of the word goes on the next
        // line.
        lines.add(text.substring(lineStart, lastSpace) as String);
        lineStart = lastSpace + 1;
        lineWidth -= widthThroughLastSpace;
        lastSpace = -1;
      } else if (i > lineStart) {
        // A word too long for a line: break it before this character.
        lines.add(text.substring(lineStart, i) as String);
        lineStart = i;
        lineWidth = charWidth;
      }
    }
  }
  lines.add(text.substring(lineStart, numChars) as String);
  return lines;
}

module AvalancheUi {
  typedef TextSectionPart as {
    // Joined with the title, e.g. "i dag" in "Fjellvær, i dag".
    :header as String?,
    :text as String,
  };

  typedef TextSectionSettings as {
    :dc as Gfx.Dc,
    // Shown above each part, joined with its header. Null for text without
    // headers, like the main text.
    :title as String?,
    :parts as Array<TextSectionPart>,
    :width as Numeric,
    :height as Numeric,
  };

  // Auto scrolling parts, each with a header and a text. The title is joined
  // with each header ("Fjellvær, i dag") to save space, and scrolls with the
  // text. Also used without a title for the main text (see MainText).
  //
  // Drawing the whole text every frame made dragging lag, but one buffered
  // bitmap for a long text, like ScrollingText uses, would be too large. So
  // the content is drawn in tiles as tall as the text area, each once, and
  // only the tiles around what's visible are kept. Watches without a
  // separate graphics memory pool, or where a tile can't be created, draw
  // the text directly.
  class TextSection {
    private const TICKS_AT_START_END = 20;
    private const SCROLL_SPEED = 2;
    // Auto scroll pause after the text is dragged on touch screens.
    private const TICKS_PAUSED_AFTER_DRAG = 30;

    private var _width as Numeric;
    private var _height as Numeric;

    private var _titleFont = Gfx.FONT_XTINY;
    private var _textFont = Gfx.FONT_SYSTEM_XTINY;

    // [header or null, the text's lines, header height, text height]. The
    // text is kept as lines, so drawing a tile or the visible part draws only
    // the lines in it: drawing the whole text into each tile took up to
    // 80 ms.
    private var _parts as Array<[String?, Array<String>, Number, Number]> = [];

    private var _titleLineHeight as Numeric;
    private var _textLineHeight as Number;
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
    private var _useTiles as Boolean = $.hasGraphicsPool();

    public function initialize(settings as TextSectionSettings) {
      var dc = settings[:dc];
      var height = settings[:height];

      _width = settings[:width];
      _height = height;
      _tileHeight = Math.ceil(height).toNumber();

      _titleLineHeight = Gfx.getFontHeight(_titleFont);
      _textLineHeight = Gfx.getFontHeight(_textFont);
      _partGap = _titleLineHeight * 0.5;

      var title = settings[:title];
      var parts = settings[:parts];
      for (var i = 0; i < parts.size(); i++) {
        var partHeader = parts[i][:header];
        var header = title != null ? title : partHeader;
        var headerHeight = header != null ? _titleLineHeight : 0;
        if (title != null && partHeader != null) {
          header = title + ", " + partHeader.toLower();
          if (dc.getTextWidthInPixels(header, _titleFont) > _width) {
            // Too long for one line on narrow screens.
            header = title + "\n" + partHeader;
            headerHeight = _titleLineHeight * 2;
          }
        }

        var lines = $.getWrappedLines(dc, parts[i][:text], _textFont, _width);
        var textHeight = lines.size() * _textLineHeight;
        _parts.add([header, lines, headerHeight, textHeight]);

        if (i > 0) {
          _contentHeight += _partGap;
        }
        _contentHeight += headerHeight + textHeight;
      }

      // The top tile, while the page is built: pages are built while nothing
      // moves (see DetailedForecastElements), so dragging onto the page only
      // copies it.
      if (_useTiles) {
        var tile = createTile(0);
        if (tile != null) {
          _tiles[0] = tile;
        } else {
          _useTiles = false;
        }
      }
    }

    public function onShow() as Void {
      _contentOffset = 0;
      _ticksAtStart = 0;
      _ticksAtEnd = 0;
      _isVisible = true;
      _ticksPausedAfterDrag = 0;
    }

    // Keeps the tiles, since the page is still sliding out (see trim).
    public function onHide() as Void {
      _isVisible = false;
    }

    // Lets go of all tiles but the top one, once the page is hidden: it opens
    // from the top again.
    public function trim() as Void {
      var top = _tiles[0];
      _tiles = {};
      if (top != null) {
        _tiles[0] = top;
      }
    }

    // Whether the text is taller than its area, so it needs ticks while it's
    // shown.
    public function isScrolling() as Boolean {
      return _contentHeight > _height;
    }

    // Returns whether the text moved and needs drawing again: not while it
    // pauses at either end or after a drag.
    public function onTick() as Boolean {
      if (!_isVisible || !isScrolling()) {
        return false;
      }

      if (_ticksPausedAfterDrag > 0) {
        _ticksPausedAfterDrag -= 1;
        return false;
      }

      if (_contentOffset < _height - _contentHeight) {
        _ticksAtEnd += 1;
        if (_ticksAtEnd <= TICKS_AT_START_END) {
          return false;
        }
        _contentOffset = 0;
        _ticksAtEnd = 0;
        return true;
      }

      if (_contentOffset == 0 && _ticksAtStart < TICKS_AT_START_END) {
        _ticksAtStart += 1;
        return false;
      }
      _ticksAtStart = 0;
      _contentOffset -= SCROLL_SPEED;
      return true;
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
      var tile = $.newOpaquePageBitmap(_width, _tileHeight);
      if (tile != null) {
        drawParts(tile.getDc(), 0, -index * _tileHeight, 0, _tileHeight);
      }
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
          if (part[0] != null) {
            dc.setColor(Gfx.COLOR_LT_GRAY, Gfx.COLOR_TRANSPARENT);
            dc.drawText(
              centerX,
              partY0,
              _titleFont,
              part[0],
              Gfx.TEXT_JUSTIFY_CENTER
            );
          }

          // Only the lines between y0 and y1.
          var lines = part[1];
          var linesY0 = partY0 + part[2];
          var first = $.max([
            ((y0 - linesY0) / _textLineHeight).toNumber(),
            0,
          ]);
          var last = $.min(
            ((y1 - linesY0) / _textLineHeight).toNumber(),
            lines.size() - 1
          );
          dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
          for (var line = first; line <= last; line++) {
            dc.drawText(
              centerX,
              linesY0 + line * _textLineHeight,
              _textFont,
              lines[line],
              Gfx.TEXT_JUSTIFY_CENTER
            );
          }
        }

        partY0 = partY1 + _partGap;
      }
    }
  }
}
