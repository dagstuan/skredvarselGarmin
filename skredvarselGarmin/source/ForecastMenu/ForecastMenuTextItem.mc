import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.Math;

// An item in the forecast list with a text, like "Velg regioner", and
// optionally a refresh icon before it.
public class ForecastMenuTextItem extends Ui.CustomMenuItem {
  private var _screenWidth as Number;
  private var _text as String;
  private var _hasRefreshIcon as Boolean;

  public function initialize(
    id as String,
    text as String,
    hasRefreshIcon as Boolean
  ) {
    CustomMenuItem.initialize(id, {});

    _screenWidth = $.getDeviceScreenWidth();
    _text = text;
    _hasRefreshIcon = hasRefreshIcon;
  }

  public function draw(dc as Gfx.Dc) {
    var width = dc.getWidth();
    var height = dc.getHeight();

    var paddingLeft = width == _screenWidth ? 10 : 0;
    var paddingRight = width == _screenWidth ? 10 : 25;

    var contentWidth = width - paddingLeft - paddingRight;

    if ($.DrawOutlines) {
      $.drawOutline(dc, paddingLeft, 0, contentWidth, height);
    }

    // A smaller font, and then no icon, if the text and icon don't fit.
    var font = Gfx.FONT_SMALL;
    var textWidth = dc.getTextWidthInPixels(_text, font);
    var iconSize = getIconSize(font);
    var gap = iconSize / 3;
    if (iconSize + gap + textWidth > contentWidth) {
      font = Gfx.FONT_TINY;
      textWidth = dc.getTextWidthInPixels(_text, font);
      iconSize = getIconSize(font);
      gap = iconSize / 3;
      if (iconSize + gap + textWidth > contentWidth) {
        iconSize = 0;
        gap = 0;
      }
    }

    var x0 = paddingLeft + (contentWidth - iconSize - gap - textWidth) / 2;
    dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
    if (iconSize > 0) {
      drawRefreshIcon(dc, x0 + iconSize / 2, height / 2, iconSize);
    }
    dc.drawText(
      x0 + iconSize + gap,
      height / 2,
      font,
      _text,
      Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER
    );

    if (self has :drawFocusIndicator) {
      drawFocusIndicator(dc);
    }
  }

  // The icon's size for text in font, or 0 without an icon.
  private function getIconSize(font as Gfx.FontType) as Number {
    return _hasRefreshIcon
      ? (Gfx.getFontHeight(font) * 0.6).toNumber()
      : 0;
  }

  // A circular arrow, size pixels across, centred on (x, y): an arc going
  // clockwise from 10 degrees (right) round to 60 degrees (top right), open
  // between them, with an arrowhead at its end pointing the way it goes.
  private function drawRefreshIcon(
    dc as Gfx.Dc,
    x as Numeric,
    y as Numeric,
    size as Number
  ) as Void {
    var penWidth = size / 7 > 2 ? size / 7 : 2;
    var head = size * 0.3;
    var radius = size / 2.0 - head * 0.5;
    if (dc has :setAntiAlias) {
      dc.setAntiAlias(true);
    }
    dc.setPenWidth(penWidth);
    dc.drawArc(x, y, radius, Gfx.ARC_CLOCKWISE, 10, 60);
    dc.setPenWidth(1);

    // The arc's end at 60 degrees, in screen coordinates (y down), and the
    // direction it goes there (clockwise) and across it.
    var angle = Math.toRadians(60);
    var endX = x + radius * Math.cos(angle);
    var endY = y - radius * Math.sin(angle);
    var alongX = Math.sin(angle);
    var alongY = Math.cos(angle);
    var acrossX = -alongY;
    var acrossY = alongX;
    dc.fillPolygon([
      [endX + alongX * head, endY + alongY * head],
      [endX + acrossX * head * 0.8, endY + acrossY * head * 0.8],
      [endX - acrossX * head * 0.8, endY - acrossY * head * 0.8],
    ]);
    if (dc has :setAntiAlias) {
      dc.setAntiAlias(false);
    }
  }

  (:gpsmap)
  function drawFocusIndicator(dc as Gfx.Dc) as Void {
    if (isFocused()) {
      dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
      dc.drawRectangle(0, 0, dc.getWidth() - 1, dc.getHeight() - 1);
    }
  }
}
