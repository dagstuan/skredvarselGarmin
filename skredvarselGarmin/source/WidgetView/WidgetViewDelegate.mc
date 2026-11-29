import Toybox.Lang;

using Toybox.WatchUi as Ui;

public class WidgetViewDelegate extends Ui.BehaviorDelegate {
  public function initialize() {
    BehaviorDelegate.initialize();
  }

  public function onSelect() as Boolean {
    var menu = new ForecastMenu();
    Ui.pushView(menu, new ForecastMenuDelegate(menu), Ui.SLIDE_LEFT);
    return true;
  }

  public function onBack() as Boolean {
    Ui.popView(WatchUi.SLIDE_DOWN);
    return true;
  }
}
