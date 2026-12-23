import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Time;

// The region whose detailed forecast is being fetched for a view on screen, and
// the delegate of the detailed forecast shown last. The user can change day
// while a fetch runs: the new day waits for the same fetch instead of starting
// its own, and gets the answer (see onReceive).
var detailedFetchRegionId as String?;
var detailedForecastDelegate as WeakReference?;

// Lets go of the days built before and after the one shown, when the graphics
// memory is full.
function releaseNeighbouringDays() as Void {
  var delegate =
    $.detailedForecastDelegate != null
      ? $.detailedForecastDelegate.get() as
        DetailedForecastViewPageLoopDelegate?
      : null;
  if (delegate != null) {
    delegate.releaseNeighbours();
  }
}

typedef DetailedWarningsViewPageLoopDelegateSettings as {
  :view as DetailedForecastView,
  :regionId as String,
  :detailedWarnings as Array<DetailedAvalancheWarning>,
  :fetchedTime as Time.Moment,
};

class DetailedForecastViewPageLoopDelegate extends DetailedForecastViewDelegate {
  private var _detailedWarnings as Array<DetailedAvalancheWarning>;
  private var _fetchedTime as Time.Moment;

  public function initialize(
    settings as DetailedWarningsViewPageLoopDelegateSettings
  ) {
    DetailedForecastViewDelegate.initialize({
      :view => settings[:view],
      :regionId => settings[:regionId],
    });

    _detailedWarnings = settings[:detailedWarnings];
    _fetchedTime = settings[:fetchedTime];
    $.detailedForecastDelegate = self.weak();
    // This day may need less memory than the one before.
    $.isGraphicsPoolFull = false;

    var isFetching = _regionId.equals($.detailedFetchRegionId);
    if (!isFetching && shouldFetch() && $.canMakeWebRequest()) {
      if ($.Debug) {
        $.log("Stale forecast, try to reload in background");
      }

      isFetching = true;
      $.detailedFetchRegionId = _regionId;
      $.loadDetailedWarningsForRegion(_regionId, method(:onReceive));
    }
    // Also when not fetching: the view may be one kept from when it was.
    _view.setIsLoading(isFetching);
  }

  // Only when stale, not on every launch like the forecast list: new data
  // rebuilds the pages while they're being read. Also when fetched before
  // "Oppdater varsler" in the forecast list.
  private function shouldFetch() as Boolean {
    var refreshRequestedAt = $.refreshRequestedAt;
    return (
      Time.now().compare(_fetchedTime) > $.TIME_TO_CONSIDER_DATA_STALE ||
      // Memory constrained devices only fetch a single day in the background,
      // refetch since we are in foreground now.
      _detailedWarnings.size() <= 1 ||
      (refreshRequestedAt != null && _fetchedTime.value() < refreshRequestedAt)
    );
  }

  public function onReceive(
    responseCode as Number,
    data as WebRequestDelegateCallbackData
  ) as Void {
    if (_regionId.equals($.detailedFetchRegionId)) {
      $.detailedFetchRegionId = null;
    }

    // The day may have changed since the fetch started: the one shown now gets
    // the answer.
    var delegate =
      $.detailedForecastDelegate != null
        ? $.detailedForecastDelegate.get() as
          DetailedForecastViewPageLoopDelegate?
        : null;
    if (delegate != null) {
      delegate.onFetched(_regionId, responseCode, data);
    }
  }

  // A fetch of regionId's forecast, started by this day or another, finished.
  public function onFetched(
    regionId as String,
    responseCode as Number,
    data as WebRequestDelegateCallbackData
  ) as Void {
    if (!_regionId.equals(regionId)) {
      return;
    }

    var isReceived = responseCode == 200 && data != null;
    if (isReceived && isSameForecast(data as Array)) {
      // Usually the case: rebuilding the view would only make it flicker and
      // jank (see isSameForecast).
      _fetchedTime = Time.now();
    } else if (isReceived) {
      var visibleDate = $.getDisplayDateForWarning(
        _detailedWarnings[_view.getIndex()]
      );
      _detailedWarnings = data as Array;
      _fetchedTime = Time.now();

      var index = $.getDateIndexForDetailedWarnings(
        _detailedWarnings,
        visibleDate
      );
      if (index == -1) {
        // The day shown is not part of the received data.
        index = $.getDateIndexForDetailedWarnings(
          _detailedWarnings,
          $.getStartDateForDetailedWarnings()
        );
      }

      _view.setWarning(index != -1 ? index : 0, _detailedWarnings);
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
      $.noteUserInput();
      switchDay(1, Ui.SLIDE_UP);
      return true;
    } else if (Ui.KEY_UP == key) {
      $.noteUserInput();
      switchDay(-1, Ui.SLIDE_DOWN);
      return true;
    }
    return DetailedForecastViewDelegate.onKey(evt);
  }

  public function onSwipe(evt as Ui.SwipeEvent) as Boolean {
    $.noteUserInput();
    var direction = evt.getDirection();
    var isVertical = direction == Ui.SWIPE_UP || direction == Ui.SWIPE_DOWN;
    if (isVertical && _view.isLatestTouchDraggingText()) {
      // The swipe dragged the text, see DetailedForecastView.onDrag.
      return true;
    }

    if (direction == Ui.SWIPE_UP) {
      switchDay(1, Ui.SLIDE_UP);
      return true;
    } else if (direction == Ui.SWIPE_DOWN) {
      switchDay(-1, Ui.SLIDE_DOWN);
      return true;
    }
    return DetailedForecastViewDelegate.onSwipe(evt);
  }

  public function releaseNeighbours() as Void {
    _view.releaseNeighbours();
  }

  // Shows the next day (step 1) or the one before (-1), looping around.
  private function switchDay(step as Number, transition as Ui.SlideType) as Void {
    var numDays = _detailedWarnings.size();
    var index = (_view.getIndex() + step + numDays) % numDays;

    // Built beforehand while this day was read, or kept from before.
    var newView = _view.takeNeighbour(index);
    if (newView == null) {
      newView = new DetailedForecastView({
        :regionId => _regionId,
        :index => index,
        :warnings => _detailedWarnings,
      });
    }
    // This day is kept, to go back to.
    _view.keepAsNeighbourOf(newView);

    Ui.switchToView(
      newView,
      new DetailedForecastViewPageLoopDelegate({
        :view => newView,
        :detailedWarnings => _detailedWarnings,
        :regionId => _regionId,
        :fetchedTime => _fetchedTime,
      }),
      transition
    );
  }
}
