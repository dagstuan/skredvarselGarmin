import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.Math;
using Toybox.WatchUi as Ui;

module AvalancheUi {
  typedef ValidExpositionsSettings as {
    :validExpositions as String,
    :radius as Numeric,
    :dangerFillColor as Gfx.ColorType,
    :nonDangerFillColor as Gfx.ColorType,
  };

  public class ValidExpositions {
    private var _radius as Numeric;
    private var _font as Ui.FontResource = $.getExpositionsFont();
    private var _fontHeight as Number = Gfx.getFontHeight(_font);

    private var _validExpositions as Array<Char>;
    private var _dangerFillColor as Gfx.ColorType;
    private var _nonDangerFillColor as Gfx.ColorType;

    // Null if there was no room for it: it's then drawn directly.
    private var _bufferedBitmap as Gfx.BufferedBitmap?;

    public function initialize(settings as ValidExpositionsSettings) {
      _radius = settings[:radius];
      _dangerFillColor = settings[:dangerFillColor];
      _nonDangerFillColor = settings[:nonDangerFillColor];
      _validExpositions = settings[:validExpositions].toCharArray();
      if (_validExpositions.size() != 8) {
        throw new SkredvarselGarminException(
          "Invalid char array for valid expositions."
        );
      }

      // Cached, see IconCache.
      var key = Lang.format("e|$1$|$2$|$3$|$4$", [
        settings[:validExpositions],
        _radius,
        _dangerFillColor,
        _nonDangerFillColor,
      ]);
      var cached = $.getCachedIcon(key);
      if (cached != null) {
        _bufferedBitmap = cached;
      } else {
        _bufferedBitmap = $.newPageBitmap({
          :width => _radius * 2,
          :height => _radius * 2 + _fontHeight,
        });
        if (_bufferedBitmap != null) {
          drawIcon(_bufferedBitmap.getDc(), 0, 0);
          $.cacheIcon(key, _bufferedBitmap);
        }
      }
    }

    private function drawIcon(
      dc as Gfx.Dc,
      x0 as Numeric,
      y0 as Numeric
    ) as Void {
      dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
      dc.drawText(
        x0 + _radius,
        y0 + _fontHeight / 2,
        _font,
        "N",
        Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER
      );

      if ($.DrawOutlines) {
        $.drawOutline(dc, x0, y0, _radius * 2, _radius * 2 + _fontHeight);
      }

      dc.setPenWidth(_radius);

      if (dc has :setAntiAlias) {
        dc.setAntiAlias(true);
      }

      var anglePerChar = 360 / 8;
      var originalStartAngle = 90 + Math.ceil(anglePerChar / 2);
      var startAngle = originalStartAngle;

      var centerX = x0 + _radius;
      var centerY = y0 + _radius + _fontHeight;

      // Draw cake slices
      for (var i = 0; i < 8; i++) {
        var currChar = _validExpositions[i];

        var endAngle = (startAngle - anglePerChar) % 360;

        if (currChar == '0') {
          dc.setColor(_nonDangerFillColor, _nonDangerFillColor);
        } else {
          dc.setColor(_dangerFillColor, _dangerFillColor);
        }

        dc.drawArc(
          centerX,
          centerY,
          _radius / 2,
          Gfx.ARC_CLOCKWISE,
          startAngle,
          endAngle
        );

        startAngle = endAngle;
      }

      var lineColor = Gfx.COLOR_BLACK;

      dc.setPenWidth(1);
      dc.setColor(lineColor, lineColor);

      // draw lines
      startAngle = originalStartAngle;
      for (var i = 0; i < 4; i++) {
        var endAngle = (startAngle + 180) % 360;
        var start = calcCirclePoint(centerX, centerY, _radius, startAngle);
        var end = calcCirclePoint(centerX, centerY, _radius, endAngle);

        dc.drawLine(start[0], start[1], end[0], end[1]);
        startAngle = (startAngle + 45) % 360;
      }
    }

    public function getSize() {
      return _radius * 2;
    }

    public function getTotalHeight() as Number {
      return _radius * 2 + _fontHeight;
    }

    public function draw(dc as Gfx.Dc, x0 as Numeric, y0 as Numeric) {
      var Y0 = y0 - _fontHeight;

      if (_bufferedBitmap != null) {
        dc.drawBitmap(x0, Y0, _bufferedBitmap);
      } else {
        drawIcon(dc, x0, Y0);
      }
    }
  }

  function calcCirclePoint(
    cX as Numeric,
    cY as Numeric,
    r as Numeric,
    theta as Numeric
  ) as Array<Numeric> {
    return [
      cX + r * Math.cos(Math.toRadians(theta)),
      cY + r * Math.sin(Math.toRadians(theta)),
    ];
  }
}
