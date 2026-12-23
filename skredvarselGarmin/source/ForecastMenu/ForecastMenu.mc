import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.Time;

// Ids of the forecast list's "Oppdater varsler" and "Velg regioner" items,
// see ForecastMenuDelegate.onSelect.
const FORECAST_MENU_REFRESH_ID = "refresh";
const FORECAST_MENU_EDIT_ID = "edit";

// The list, while something else is shown on top of it.
var coveredForecastMenu as WeakReference?;

// Lets go of the covered list's bitmaps, when the graphics memory is short.
// The items on screen are then drawn again when going back to it.
function releaseForecastListBitmaps() as Void {
  var menu =
    $.coveredForecastMenu != null
      ? $.coveredForecastMenu.get() as ForecastMenu?
      : null;
  if (menu != null) {
    menu.releaseBitmaps(-1);
  }
}

public class ForecastMenu extends Ui.CustomMenu {
  private const _marginLeftRightPercent = 0.13;
  // After the list is shown, the items not drawn yet are prepared one per
  // tick (see ForecastMenuItem.prepare), so scrolling to them only copies
  // their bitmaps.
  private const PREPARE_TICK_MS = 100;
  // Items this far from the selected one can be on screen.
  private const MAX_VISIBLE_DISTANCE = 2;

  private var _existingRegionIds as Array<String> = new [0];
  private var _items as Array<ForecastMenuItem> = [];

  private var _titleBitmap as Gfx.BufferedBitmap?;
  // The danger level icon in the title, from the favorite region's forecast.
  private var _titleIcon as ResourceId?;
  private var _footerTextBitmap as Gfx.BufferedBitmap?;
  // The time in the footer: when the forecast updated longest ago was stored.
  private var _footerTime as Number?;

  private var _font = Gfx.FONT_XTINY;
  private var _fontHeight = Gfx.getFontHeight(_font);

  private var _screenHeight = $.getDeviceScreenHeight();

  public function initialize() {
    var menuElementsHeight = 60;
    if (_screenHeight > 260) {
      menuElementsHeight += ((_screenHeight - 260) * 0.2).toNumber();
    }

    CustomMenu.initialize(menuElementsHeight, Gfx.COLOR_BLACK, {});
  }

  function onShow() {
    var selectedRegionIds = $.getSelectedRegionIds();
    var numRegions = selectedRegionIds.size();

    if (numRegions == 0) {
      _existingRegionIds = selectedRegionIds;
      deleteAllItems();

      var useLocation = $.getUseLocation();
      if (useLocation) {
        addForecastItem(
          new ForecastMenuItem({ :menu => self, :isLocationForecast => true })
        );
      }

      addActionItems(useLocation);
      redrawTitleAndFooter();
      return;
    }

    var regionsChanged = false;
    if (numRegions != _existingRegionIds.size()) {
      regionsChanged = true;
    } else {
      for (var i = 0; i < selectedRegionIds.size(); i++) {
        if (!selectedRegionIds[i].equals(_existingRegionIds[i])) {
          regionsChanged = true;
          break;
        }
      }
    }

    if (regionsChanged) {
      deleteAllItems();

      var useLocation = $.getUseLocation();
      if (useLocation) {
        addForecastItem(
          new ForecastMenuItem({ :menu => self, :isLocationForecast => true })
        );
      }

      for (var i = 0; i < selectedRegionIds.size(); i++) {
        addForecastItem(
          new ForecastMenuItem({
            :menu => self,
            :regionId => selectedRegionIds[i],
          })
        );
      }

      addActionItems(true);
      setFocus(0);
      redrawTitleAndFooter();
    }

    _existingRegionIds = selectedRegionIds;
    startPreparing();
    $.forecastMenu = self;
    $.coveredForecastMenu = null;
  }

  function onHide() {
    stopPreparing();
    $.forecastMenu = null;
    // Leaves graphics memory for the detailed forecast shown on top of the
    // list: with ten regions, the items' bitmaps take half of it on a fenix 8.
    // The ones that will be on screen when going back are kept if there's room
    // (see releaseForecastListBitmaps), and the others are prepared again then.
    if ($.hasGraphicsPool()) {
      $.coveredForecastMenu = self.weak();
      releaseBitmaps(MAX_VISIBLE_DISTANCE);
    }
  }

  // Lets go of the bitmaps of the items further than maxDistance from the
  // selected one: -1 for all of them.
  public function releaseBitmaps(maxDistance as Number) as Void {
    var selected = -1;
    for (var i = 0; i < _items.size(); i++) {
      if (_items[i].isFocused()) {
        selected = i;
      }
    }
    if (selected == -1 && maxDistance >= 0) {
      return;
    }
    for (var i = 0; i < _items.size(); i++) {
      if ((i - selected).abs() > maxDistance) {
        _items[i].releaseBitmap();
      }
    }
  }

  // Fetches the location forecast again, after a GPS fix showed the watch
  // has moved.
  public function refreshLocationForecast() as Void {
    for (var i = 0; i < _items.size(); i++) {
      if (_items[i].isLocationForecast()) {
        _items[i].refresh();
      }
    }
  }

  // Called when an item is drawn. The first time at launch, the work held
  // back until the list was on screen runs right after this frame.
  public function onItemDrawn() as Void {
    if (!$.startupWorkDone && !$.hasAppTick(:firstFrame)) {
      $.scheduleAppTick(:firstFrame, method(:onFirstFrame), 1, false);
    }
  }

  // The complication update, the position check and the items' fetches,
  // after the list's first frame (see runStartupWork).
  public function onFirstFrame() as Void {
    $.runStartupWork();
    for (var i = 0; i < _items.size(); i++) {
      _items[i].startPendingFetch();
    }
  }

  private function addForecastItem(item as ForecastMenuItem) as Void {
    addItem(item);
    _items.add(item);
  }

  private function startPreparing() as Void {
    if (!$.hasAppTick(self)) {
      $.scheduleAppTick(self, method(:onPrepareTick), PREPARE_TICK_MS, true);
    }
  }

  private function stopPreparing() as Void {
    $.cancelAppTick(self);
  }

  // Prepares the next item that isn't, and stops when all are. Waits for the
  // first item to be drawn, which gives the size to draw them in.
  public function onPrepareTick() as Void {
    if ($.forecastMenuItemSize == null) {
      return;
    }
    for (var i = 0; i < _items.size(); i++) {
      if (_items[i].prepare()) {
        updateFooterTime();
        return;
      }
    }
    stopPreparing();
    updateFooterTime();
  }

  private function updateFooterTime() as Void {
    if (getLastUpdatedTime() != _footerTime) {
      _footerTextBitmap = null;
      Ui.requestUpdate();
    }
  }

  // An item got its fetched forecast. Redraws the title and footer only if
  // what they show changed.
  public function onItemUpdated(
    item as ForecastMenuItem,
    changed as Boolean
  ) as Void {
    if (changed && getTitleIcon() != _titleIcon) {
      _titleBitmap = null;
    }
    updateFooterTime();
    Ui.requestUpdate();
  }

  // The danger level icon for today in the favorite region, from its item.
  private function getTitleIcon() as ResourceId {
    var favoriteRegionId =
      _existingRegionIds.size() > 0 ? _existingRegionIds[0] : null;
    var forecast = null;
    for (var i = 0; favoriteRegionId != null && i < _items.size(); i++) {
      var item = _items[i];
      if (
        !item.isLocationForecast() &&
        favoriteRegionId.equals(item.getRegionId())
      ) {
        forecast = item.getForecast() as SimpleAvalancheForecast?;
        break;
      }
    }
    return $.getIconResourceForForecast(forecast);
  }

  // "Oppdater varsler" when there are forecasts to refresh, and "Velg
  // regioner".
  private function addActionItems(hasForecasts as Boolean) as Void {
    if (hasForecasts) {
      addItem(
        new ForecastMenuTextItem(
          FORECAST_MENU_REFRESH_ID,
          $.getOrLoadResourceString("Oppdater varsler", :Refresh),
          true
        )
      );
    }
    addItem(
      new ForecastMenuTextItem(
        FORECAST_MENU_EDIT_ID,
        $.getOrLoadResourceString("Velg regioner", :PickRegions),
        false
      )
    );
  }

  // "Oppdater varsler": fetches every forecast in the list again, and makes
  // detailed forecasts fetched before now count as stale (see
  // refreshRequestedAt).
  public function refresh() as Void {
    $.refreshRequestedAt = Time.now().value();
    for (var i = 0; ; i++) {
      var item = getItem(i);
      if (item == null) {
        break;
      }
      if (item instanceof ForecastMenuItem) {
        item.refresh();
      }
    }
    if (Ui has :showToast) {
      Ui.showToast(
        $.getOrLoadResourceString("Oppdaterer...", :Refreshing),
        null
      );
    }
  }

  function drawTitle(dc as Gfx.Dc) {
    if (_titleBitmap == null) {
      var width = dc.getWidth();
      var height = dc.getHeight();

      _titleBitmap = $.newBufferedBitmap({
        :width => width,
        :height => height,
      });
      var bufferedDc = _titleBitmap.getDc();

      bufferedDc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
      bufferedDc.clear();

      _titleIcon = getTitleIcon();
      var icon = $.loadResource(_titleIcon) as Ui.BitmapResource;
      var text = $.getOrLoadResourceString("Skredvarsel", :AppName);

      if (self has :drawTitleIconInline) {
        drawTitleIconInline(bufferedDc, icon, text, width, height);
      } else {
        var iconX = width / 2 - $.getHalfWidthDangerLevelIcon();
        bufferedDc.drawBitmap(iconX, 10, icon);
        bufferedDc.drawText(
          width / 2,
          height / 2 + 15,
          _font,
          text,
          Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
      }

      bufferedDc.setPenWidth(1);
      bufferedDc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);

      var offsetFromBottom = height * 0.15;
      var marginLeftRight = width * _marginLeftRightPercent;

      bufferedDc.drawLine(
        marginLeftRight,
        height - offsetFromBottom,
        width - marginLeftRight,
        height - offsetFromBottom
      );
    }

    dc.drawBitmap(0, 0, _titleBitmap);
  }

  (:gpsmap)
  protected function drawTitleIconInline(bufferedDc as Gfx.Dc, icon as Ui.BitmapResource, text as Ui.Resource, width as Number, height as Number) as Void {
    var iconWidth = icon.getWidth();
    var iconHeight = icon.getHeight();
    var textWidth = bufferedDc.getTextWidthInPixels(text, _font);
    var gap = 8;
    var totalWidth = iconWidth + gap + textWidth;
    var startX = (width - totalWidth) / 2;

    bufferedDc.drawBitmap(startX, (height - iconHeight) / 2, icon);
    bufferedDc.drawText(
      startX + iconWidth + gap,
      height / 2,
      _font,
      text,
      Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER
    );
  }

  public function drawFooter(dc as Gfx.Dc) {
    var width = dc.getWidth();
    if (_footerTextBitmap == null && _existingRegionIds.size() > 0) {
      var lastUpdatedTime = getLastUpdatedTime();
      _footerTime = lastUpdatedTime;

      if (lastUpdatedTime != null) {
        _footerTextBitmap = $.newBufferedBitmap({
          :width => width,
          :height => _fontHeight,
        });
        var bufferedDc = _footerTextBitmap.getDc();

        bufferedDc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

        var formattedTimestamp = $.getFormattedTimestamp(
          new Time.Moment(lastUpdatedTime)
        );

        var text = Lang.format("$1$ $2$", [
          $.getOrLoadResourceString("Oppdatert", :Updated),
          formattedTimestamp,
        ]);

        bufferedDc.drawText(
          width / 2,
          _fontHeight / 2,
          _font,
          text,
          Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER
        );
      }
    }

    if (_footerTextBitmap != null) {
      dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
      dc.clear();
      dc.setPenWidth(1);

      var offsetFromTop = 15;
      var marginLeftRight = width * _marginLeftRightPercent;

      dc.drawLine(
        marginLeftRight,
        offsetFromTop,
        width - marginLeftRight,
        offsetFromTop
      );

      var textOffsetFromTop = 35;
      if (_screenHeight > 260) {
        textOffsetFromTop += ((_screenHeight - 260) * 0.1).toNumber();
      }

      dc.drawBitmap(0, textOffsetFromTop - _fontHeight / 2, _footerTextBitmap);
    }
  }

  // When the forecast updated longest ago was stored, of the regions (not the
  // location), from the items read so far.
  private function getLastUpdatedTime() as Number? {
    var oldest = null;
    for (var i = 0; i < _items.size(); i++) {
      var item = _items[i];
      var time = item.isLocationForecast() ? null : item.getStoredTime();
      if (time != null && (oldest == null || time < oldest)) {
        oldest = time;
      }
    }
    return oldest;
  }

  function deleteAllItems() {
    _items = [];
    var deleteResult = deleteItem(0);
    while (deleteResult != null) {
      deleteResult = deleteItem(0);
    }
  }

  public function redrawTitleAndFooter() {
    _titleBitmap = null;
    _footerTextBitmap = null;

    Ui.requestUpdate();
  }
}

// The danger level icon for today in the favorite region, read from Storage.
function getIconResourceForForecastMenu() as ResourceId {
  var favoriteRegionId = $.getFavoriteRegionId();
  var data =
    favoriteRegionId != null
      ? $.getSimpleForecastForRegion(favoriteRegionId)
      : null;
  return $.getIconResourceForForecast(
    data != null ? data[0] as SimpleAvalancheForecast : null
  );
}

// The danger level icon for today in forecast, or level 2 without one.
function getIconResourceForForecast(
  forecast as SimpleAvalancheForecast?
) as ResourceId {
  return forecast != null
    ? $.getIconResourceForDangerLevel($.getDangerLevelToday(forecast))
    : $.Rez.Drawables.Level2;
}
