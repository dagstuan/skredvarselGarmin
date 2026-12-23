import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.Math;

module AvalancheUi {
  class ForecastElementsIndicator {
    private var _numElements as Number;

    private var _indicatorWidth = 4;
    private var _paddingFromEdge = _indicatorWidth;

    private var _degreesPerElement = 3;
    private var _degreesPaddingBetweenElements = 2;

    private var _centerAngle = 30;
    private var _totalLengthDegrees as Number;

    // The arcs for _bitmapIndex, and [x, y, width, height] of the part of the
    // screen they cover: anti-aliased arcs take a few ms on a fenix 8, and
    // they only change when the page does.
    private var _bitmap as Gfx.BufferedBitmap?;
    private var _bitmapIndex as Number = -1;
    private var _box as Array<Number>?;

    public function initialize(numElements as Number) {
      _numElements = numElements;

      var degreesPadding = _degreesPaddingBetweenElements * (_numElements - 1);

      _totalLengthDegrees = _numElements * _degreesPerElement + degreesPadding;
    }

    public function draw(dc as Gfx.Dc, selectedIndex as Number) as Void {
      if (_numElements < 2) {
        return;
      }

      var cX = dc.getWidth() / 2;
      var cY = dc.getHeight() / 2;
      var rad = dc.getWidth() / 2 - _paddingFromEdge; // Assume circular screen

      if (!$.hasGraphicsPool()) {
        drawArcs(dc, cX, cY, rad, selectedIndex);
        return;
      }

      if (_box == null) {
        var startAngle = _centerAngle + _totalLengthDegrees / 2;
        _box = getArcBox(
          cX,
          cY,
          rad,
          _indicatorWidth,
          startAngle - _totalLengthDegrees,
          startAngle
        );
      }
      var box = _box as Array<Number>;

      if (_bitmapIndex != selectedIndex) {
        _bitmapIndex = selectedIndex;
        if (_bitmap == null) {
          _bitmap = $.newPageBitmap({ :width => box[2], :height => box[3] });
        }
        if (_bitmap != null) {
          // Transparent, so it doesn't cover anything near the edge.
          var bitmapDc = _bitmap.getDc();
          bitmapDc.setColor(Gfx.COLOR_TRANSPARENT, Gfx.COLOR_TRANSPARENT);
          bitmapDc.clear();
          drawArcs(bitmapDc, cX - box[0], cY - box[1], rad, selectedIndex);
        }
      }

      if (_bitmap != null) {
        dc.drawBitmap(box[0], box[1], _bitmap);
      } else {
        drawArcs(dc, cX, cY, rad, selectedIndex);
      }
    }

    private function drawArcs(
      dc as Gfx.Dc,
      cX as Numeric,
      cY as Numeric,
      rad as Numeric,
      selectedIndex as Number
    ) as Void {
      if (dc has :setAntiAlias) {
        dc.setAntiAlias(true);
      }

      dc.setPenWidth(_indicatorWidth);

      var angle = _centerAngle + _totalLengthDegrees / 2;

      for (var i = 0; i < _numElements; i++) {
        dc.setColor(
          i == selectedIndex ? Gfx.COLOR_LT_GRAY : Gfx.COLOR_DK_GRAY,
          Gfx.COLOR_TRANSPARENT
        );

        dc.drawArc(
          cX,
          cY,
          rad,
          Gfx.ARC_CLOCKWISE,
          angle,
          angle - _degreesPerElement
        );

        angle = angle - _degreesPerElement - _degreesPaddingBetweenElements;
      }
    }
  }

  // [x, y, width, height] of the rectangle that an arc covers, with its pen
  // width pen, between the angles from and to (degrees, counterclockwise from
  // three o'clock, from < to), and a margin of 2 pixels.
  function getArcBox(
    centerX as Numeric,
    centerY as Numeric,
    radius as Numeric,
    pen as Numeric,
    from as Numeric,
    to as Numeric
  ) as Array<Number> {
    // The ends, and the points in between that are furthest out.
    var angles = [from, to] as Array<Numeric>;
    for (var angle = -360; angle <= 720; angle += 90) {
      if (angle > from && angle < to) {
        angles.add(angle);
      }
    }

    var minX = centerX + radius + pen;
    var maxX = centerX - radius - pen;
    var minY = centerY + radius + pen;
    var maxY = centerY - radius - pen;
    var radii = [radius - pen / 2.0, radius + pen / 2.0];
    for (var i = 0; i < angles.size(); i++) {
      var radians = Math.toRadians(angles[i]);
      for (var j = 0; j < 2; j++) {
        var x = centerX + radii[j] * Math.cos(radians);
        var y = centerY - radii[j] * Math.sin(radians);
        minX = $.min(minX, x);
        maxX = $.max([maxX, x]);
        minY = $.min(minY, y);
        maxY = $.max([maxY, y]);
      }
    }

    var left = Math.floor(minX - 2).toNumber();
    var top = Math.floor(minY - 2).toNumber();
    return [
      left,
      top,
      Math.ceil(maxX + 2).toNumber() - left,
      Math.ceil(maxY + 2).toNumber() - top,
    ];
  }
}
