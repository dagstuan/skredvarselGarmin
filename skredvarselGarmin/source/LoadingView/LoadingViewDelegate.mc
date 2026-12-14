import Toybox.Lang;

using Toybox.WatchUi as Ui;

class LoadingViewDelegate extends Ui.BehaviorDelegate {
  // Set when the view is a refresh of the forecast list, so backing out
  // stops it waiting for answers.
  private var _menu as ForecastMenu?;

  public function initialize(menu as ForecastMenu?) {
    BehaviorDelegate.initialize();
    _menu = menu;
  }

  public function onBack() as Boolean {
    if (_menu != null) {
      _menu.onRefreshCancelled();
    }
    Ui.popView(Ui.SLIDE_RIGHT);
    return true;
  }
}
