import Toybox.Lang;

using Toybox.WatchUi as Ui;

typedef DetailedWarningsViewDelegateSettings as {
  :view as DetailedForecastView,
  :regionId as String,
};

class DetailedForecastViewDelegate extends Ui.BehaviorDelegate {
  hidden var _view as DetailedForecastView;
  hidden var _regionId as String;

  public function initialize(settings as DetailedWarningsViewDelegateSettings) {
    BehaviorDelegate.initialize();

    _view = settings[:view];
    _regionId = settings[:regionId];
  }

  public function onMenu() {
    var menu = new DetailedForecastViewMenu();

    var selectedRegionIds = $.getSelectedRegionIds();
    var favoriteRegionId = $.getFavoriteRegionId();

    var setAsFavoriteMenuItemText = favoriteRegionId.equals(_regionId)
      ? $.getOrLoadResourceString("Fjern favoritt", :RemoveAsFavorite)
      : $.getOrLoadResourceString("Sett som favoritt", :SetAsFavorite);

    if (selectedRegionIds.size() > 1) {
      menu.addItem(
        new MenuItem(
          setAsFavoriteMenuItemText,
          null,
          $.DETAILED_FORECAST_MENU_SET_AS_FAVORITE_ID,
          {}
        )
      );
    }

    menu.addItem(
      new MenuItem(
        $.getOrLoadResourceString("Fjern", :Remove),
        null,
        $.DETAILED_FORECAST_MENU_REMOVE_ID,
        {}
      )
    );

    Ui.pushView(
      menu,
      new DetailedForecastViewMenuDelegate(_regionId),
      Ui.SLIDE_BLINK
    );

    return true;
  }

  public function onDrag(evt as Ui.DragEvent) as Boolean {
    return _view.onDrag(evt);
  }

  public function onSwipe(evt as Ui.SwipeEvent) as Boolean {
    var direction = evt.getDirection();
    if (direction != Ui.SWIPE_LEFT && direction != Ui.SWIPE_RIGHT) {
      return false;
    }

    if ($.isLatestTouchDragged) {
      // The pages follow the finger, see DetailedForecastView.onDrag.
      return true;
    } else if (direction == Ui.SWIPE_LEFT) {
      _view.goToNextVisibleElement();
    } else {
      _view.goToPreviousVisibleElement();
    }
    return true;
  }

  public function onKey(evt as Ui.KeyEvent) as Boolean {
    if (Ui.KEY_ENTER == evt.getKey()) {
      _view.goToNextVisibleElement();
      return true;
    }
    return false;
  }
}
