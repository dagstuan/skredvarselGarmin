import Toybox.Lang;

using Toybox.WatchUi as Ui;

class LoadingView extends Ui.ProgressBar {
  public function initialize(text as String?) {
    var loadingText =
      text != null ? text : $.getOrLoadResourceString("Laster...", :Loading);

    ProgressBar.initialize(loadingText, null);
  }
}
