import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;

public class IntermediateBaseView extends Ui.View {
  private var _firstShow as Boolean;

  private var _textArea as Ui.Drawable?;

  private var _hitBackToExitText as String?;

  public function initialize() {
    View.initialize();

    _firstShow = true;
  }

  public function onShow() {
    if (_firstShow) {
      var menu = new ForecastMenu();
      Ui.pushView(menu, new ForecastMenuDelegate(menu), Ui.SLIDE_IMMEDIATE);
      _firstShow = false;
    }

    _hitBackToExitText = $.getOrLoadResourceString(
      "Trykk tilbake for å avslutte.",
      :HitBackToExit
    );
  }

  public function onUpdate(dc as Gfx.Dc) {
    dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_BLACK);
    dc.clear();

    if (_textArea == null) {
      _textArea = $.newCenteredText(dc, _hitBackToExitText, [
        Gfx.FONT_MEDIUM,
        Gfx.FONT_SMALL,
        Gfx.FONT_XTINY,
      ]);
    }
    _textArea.draw(dc);
  }

  public function onHide() {
    _hitBackToExitText = null;
    _textArea = null;
  }
}
