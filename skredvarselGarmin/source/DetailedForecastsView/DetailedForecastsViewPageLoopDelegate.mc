import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Time;

typedef DetailedWarningsViewPageLoopDelegateSettings as {
  :visibleDate as Time.Moment,
  :view as DetailedForecastView,
  :regionId as String,
  :detailedWarnings as Array<DetailedAvalancheWarning>,
  :fetchedTime as Time.Moment,
};

class DetailedForecastViewPageLoopDelegate extends DetailedForecastViewDelegate {
  private var _visibleDate as Time.Moment;

  private var _detailedWarnings as Array<DetailedAvalancheWarning>;
  private var _fetchedTime as Time.Moment;

  public function initialize(
    settings as DetailedWarningsViewPageLoopDelegateSettings
  ) {
    DetailedForecastViewDelegate.initialize({
      :view => settings[:view],
      :regionId => settings[:regionId],
    });

    _visibleDate = settings[:visibleDate];
    _detailedWarnings = settings[:detailedWarnings];
    _fetchedTime = settings[:fetchedTime];

    var dataAge = Time.now().compare(_fetchedTime);

    // Memory constrained devices only fetch a single day in the background, refetch since we are in foreground now.
    var numWarnings = _detailedWarnings.size();

    // Only when stale, not on every launch like the forecast list: new data
    // rebuilds the pages while they're being read. Also when fetched before
    // "Oppdater varsler" in the forecast list.
    var refreshRequestedAt = $.refreshRequestedAt;
    var isRefreshRequested =
      refreshRequestedAt != null && _fetchedTime.value() < refreshRequestedAt;
    if (
      (dataAge > $.TIME_TO_CONSIDER_DATA_STALE ||
        numWarnings <= 1 ||
        isRefreshRequested) &&
      $.canMakeWebRequest()
    ) {
      if ($.Debug) {
        $.log("Stale forecast, try to reload in background");
      }

      _view.setIsLoading(true);
      $.loadDetailedWarningsForRegion(
        settings[:regionId],
        method(:onReceive),
        true
      );
    }
  }

  public function onReceive(
    responseCode as Number,
    data as WebRequestDelegateCallbackData
  ) as Void {
    var isReceived = responseCode == 200 && data != null;
    if (isReceived && isSameForecast(data as Array)) {
      // Usually the case: rebuilding the view would only make it flicker and
      // jank (see isSameForecast).
      _fetchedTime = Time.now();
    } else if (isReceived) {
      _detailedWarnings = data as Array;
      _fetchedTime = Time.now();

      var index = $.getDateIndexForDetailedWarnings(
        _detailedWarnings,
        _visibleDate
      );

      if (index == -1) {
        // Visible date is not part of received data.
        _visibleDate = $.getStartDateForDetailedWarnings();
        index = $.getDateIndexForDetailedWarnings(
          _detailedWarnings,
          _visibleDate
        );

        if (index == -1) {
          // Still cant find the damn index.
          index = 0;
          _visibleDate = $.getDisplayDateForWarning(_detailedWarnings[index]);
        }
      }

      _view.setWarning(index, _detailedWarnings, _fetchedTime);
    }

    _view.setIsLoading(false);

    Ui.requestUpdate();
  }

  // Whether fetched warnings show the same as the ones shown: the same days,
  // each published at the same time with the same danger level. A forecast
  // is published again when anything in it changes, so then the view doesn't
  // need to be rebuilt.
  private function isSameForecast(warnings as Array) as Boolean {
    if (warnings.size() != _detailedWarnings.size()) {
      return false;
    }

    for (var i = 0; i < warnings.size(); i++) {
      var shown = _detailedWarnings[i] as DetailedAvalancheWarning;
      var fetched = warnings[i] as DetailedAvalancheWarning;
      if (
        shown["dangerLevel"] != fetched["dangerLevel"] ||
        !$.equalsNullable(shown["published"], fetched["published"]) ||
        !$.equalsNullable(
          (shown["validity"] as Array)[1],
          (fetched["validity"] as Array)[1]
        )
      ) {
        return false;
      }
    }
    return true;
  }

  public function onKey(evt as Ui.KeyEvent) as Boolean {
    var key = evt.getKey();
    if (Ui.KEY_DOWN == key) {
      onNxtPage();
      return true;
    } else if (Ui.KEY_UP == key) {
      onPrevPage();
      return true;
    }
    return DetailedForecastViewDelegate.onKey(evt);
  }

  public function onSwipe(evt as Ui.SwipeEvent) as Boolean {
    var direction = evt.getDirection();
    var isVertical = direction == Ui.SWIPE_UP || direction == Ui.SWIPE_DOWN;
    if (isVertical && _view.isLatestTouchDraggingText()) {
      // The swipe dragged the text, see DetailedForecastView.onDrag.
      return true;
    }

    if (direction == Ui.SWIPE_UP) {
      onNxtPage();
      return true;
    } else if (direction == Ui.SWIPE_DOWN) {
      onPrevPage();
      return true;
    }
    return DetailedForecastViewDelegate.onSwipe(evt);
  }

  private function onNxtPage() as Void {
    var newVisibleDate = $.addDays(_visibleDate, 1);

    var newIndex = $.getDateIndexForDetailedWarnings(
      _detailedWarnings,
      newVisibleDate
    );

    if (newIndex == -1) {
      // Loop around
      newIndex = 0;
      _visibleDate = $.getDisplayDateForWarning(_detailedWarnings[newIndex]);
    } else {
      _visibleDate = newVisibleDate;
    }

    var newView = getView(newIndex);
    Ui.switchToView(newView, getDelegate(newView), Ui.SLIDE_UP);
  }

  private function onPrevPage() as Void {
    var newVisibleDate = $.subtractDays(_visibleDate, 1);

    var newIndex = $.getDateIndexForDetailedWarnings(
      _detailedWarnings,
      newVisibleDate
    );

    if (newIndex == -1) {
      // Loop around
      newIndex = _detailedWarnings.size() - 1;
      _visibleDate = $.getDisplayDateForWarning(_detailedWarnings[newIndex]);
    } else {
      _visibleDate = newVisibleDate;
    }

    var newView = getView(newIndex);
    Ui.switchToView(newView, getDelegate(newView), Ui.SLIDE_DOWN);
  }

  private function getView(index as Number) as DetailedForecastView {
    return new DetailedForecastView({
      :regionId => _regionId,
      :index => index,
      :warnings => _detailedWarnings,
      :fetchedTime => _fetchedTime,
    });
  }

  private function getDelegate(newView as DetailedForecastView) {
    return new DetailedForecastViewPageLoopDelegate({
      :visibleDate => _visibleDate,
      :view => newView,
      :detailedWarnings => _detailedWarnings,
      :regionId => _regionId,
      :fetchedTime => _fetchedTime,
    });
  }
}
