import Toybox.Lang;

using Toybox.Graphics as Gfx;

module AvalancheUi {
  public enum ArrowDirection {
    UP = 0,
    DOWN = 1,
  }

  typedef ArrowSettings as {
    :locX as Numeric,
    :locY as Numeric,
    :width as Numeric,
    :height as Numeric,
    :color as Gfx.ColorType,
    :direction as ArrowDirection,
  };

  public class Arrow {
    private var _width as Numeric;
    private var _height as Numeric;
    private var _color as Gfx.ColorType;
    private var _direction as ArrowDirection;

    // Null if there was no room for it: it's then drawn directly.
    private var _bufferedBitmap as Gfx.BufferedBitmap?;

    public function initialize(settings as ArrowSettings) {
      _width = settings[:width];
      _height = settings[:height];
      _color = settings[:color];
      _direction = settings[:direction];

      createBufferedBitmap();
    }

    public function getWidth() {
      return _width;
    }

    public function draw(dc as Gfx.Dc, x0 as Numeric, y0 as Numeric) {
      if (_bufferedBitmap != null) {
        dc.drawBitmap(x0, y0, _bufferedBitmap);
      } else {
        drawArrow(dc, x0, y0);
      }
    }

    private function createBufferedBitmap() {
      _bufferedBitmap = $.newPageBitmap({
        :width => _width,
        :height => _height,
        :palette => [Gfx.COLOR_TRANSPARENT, _color],
      });

      if (_bufferedBitmap != null) {
        drawArrow(_bufferedBitmap.getDc(), 0, 0);
      }
    }

    private function drawArrow(
      dc as Gfx.Dc,
      x0 as Numeric,
      y0 as Numeric
    ) as Void {
      dc.setColor(_color, _color);

      if (_direction == UP) {
        drawUpArrow(dc, x0, y0);
      } else if (_direction == DOWN) {
        drawDownArrow(dc, x0, y0);
      }
    }

    private function drawUpArrow(
      dc as Gfx.Dc,
      x0 as Numeric,
      y0 as Numeric
    ) as Void {
      var shaftWidth = 0.3334 * _width;
      var shaftY0 = y0 + 0.5 * _height;
      var x1 = x0 + _width;
      var y1 = y0 + _height;

      dc.fillPolygon([
        [x0, shaftY0],
        [x0 + _width / 2, y0],
        [x1, shaftY0],
        [x1 - shaftWidth, shaftY0],
        [x1 - shaftWidth, y1],
        [x0 + shaftWidth, y1],
        [x0 + shaftWidth, shaftY0],
      ]);
    }

    private function drawDownArrow(
      dc as Gfx.Dc,
      x0 as Numeric,
      y0 as Numeric
    ) as Void {
      var shaftWidth = 0.3334 * _width;
      var shaftY1 = y0 + 0.5 * _height;
      var shaftX0 = x0 + (_width - shaftWidth) / 2;

      dc.fillPolygon([
        [x0, shaftY1],
        [shaftX0, shaftY1],
        [shaftX0, y0],
        [shaftX0 + shaftWidth, y0],
        [shaftX0 + shaftWidth, shaftY1],
        [x0 + _width, shaftY1],
        [x0 + _width / 2, y0 + _height],
      ]);
    }
  }
}
