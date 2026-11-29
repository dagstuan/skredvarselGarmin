using Toybox.WatchUi as Ui;

public // Ids of the detailed forecast menu's items, see
// DetailedForecastViewMenuDelegate.onSelect.
const DETAILED_FORECAST_MENU_SET_AS_FAVORITE_ID = "setAsFavorite";
const DETAILED_FORECAST_MENU_REMOVE_ID = "remove";

class DetailedForecastViewMenu extends Ui.Menu2 {
  public function initialize() {
    Menu2.initialize({ :title => $.getOrLoadResourceString("Rediger", :Edit) });
  }
}
