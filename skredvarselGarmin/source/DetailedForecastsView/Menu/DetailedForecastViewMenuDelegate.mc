import Toybox.Lang;

using Toybox.WatchUi as Ui;

public class DetailedForecastViewMenuDelegate extends Ui.Menu2InputDelegate {
  private var _regionId as String;

  public function initialize(regionId as String) {
    Menu2InputDelegate.initialize();
    _regionId = regionId;
  }

  public function onSelect(item as Ui.MenuItem) as Void {
    var id = item.getId();

    if (id.equals($.DETAILED_FORECAST_MENU_SET_AS_FAVORITE_ID)) {
      $.toggleFavoriteRegion(_regionId);
      Ui.popView(Ui.SLIDE_RIGHT);
      Ui.requestUpdate();
    } else if (id.equals($.DETAILED_FORECAST_MENU_REMOVE_ID)) {
      Ui.popView(Ui.SLIDE_IMMEDIATE);
      Ui.popView(Ui.SLIDE_RIGHT);
      $.removeSelectedRegion(_regionId);
      Ui.requestUpdate();
    }
  }
}
