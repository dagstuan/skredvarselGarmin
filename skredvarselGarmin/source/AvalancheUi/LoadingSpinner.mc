import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.System;

module AvalancheUi {
  typedef LoadingSpinnerSettings as {
    :locX as Numeric,
    :locY as Numeric,
    :radius as Numeric,
  };

  public class LoadingSpinner {
    private var _locX as Numeric;
    private var _locY as Numeric;
    private var _radius as Numeric;

    private var _startedAt as Number = System.getTimer();
    private const MS_PER_REVOLUTION = 900;

    private var _penWidth = 2;

    public function initialize(settings as LoadingSpinnerSettings) {
      _radius = settings[:radius];
      _locX = settings[:locX];
      _locY = settings[:locY];
    }

    public function draw(dc as Gfx.Dc) {
      if (dc has :setAntiAlias) {
        dc.setAntiAlias(true);
      }

      dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
      dc.setPenWidth(_penWidth);

      // Keep the rotation speed steady when a redraw arrives late.
      var elapsed = (System.getTimer() - _startedAt) % MS_PER_REVOLUTION;
      var angle = 359 - (elapsed * 360) / MS_PER_REVOLUTION;
      dc.drawArc(
        _locX,
        _locY,
        _radius - _penWidth / 2.0,
        Gfx.ARC_CLOCKWISE,
        angle,
        (angle + 90) % 360
      );
      dc.setPenWidth(1);
    }
  }
}
