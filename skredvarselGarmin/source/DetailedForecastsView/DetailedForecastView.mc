import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.System;

using AvalancheUi;

// True if the latest touch was reported as a drag. Sideways swipes are then
// ignored, since DetailedForecastView.onDrag moves the pages.
var isLatestTouchDragged as Boolean = false;

typedef DetailedForecastViewSettings as {
  :regionId as String,
  :index as Number,
  :warnings as Array<DetailedAvalancheWarning>,
};

class DetailedForecastView extends Ui.View {
  private const TICK_DURATION = 100;

  // Watches without drag events leave out what's marked hasDrag (see
  // monkey.jungle).
  (:hasDrag)
  private enum DragMode {
    DRAG_MODE_NONE,
    DRAG_MODE_UNDECIDED,
    DRAG_MODE_TEXT,
    DRAG_MODE_SIDEWAYS,
  }
  // Movement before a drag counts as horizontal or vertical.
  (:hasDrag)
  private const DRAG_SLOP = 8;
  // Releasing a sideways drag at least this fast, in screens per second,
  // flicks to the next or previous page, even if it wasn't dragged far
  // enough.
  (:hasDrag)
  private const FLICK_SPEED = 1.5;
  // The speed of a drag is measured over at least this long. Drag events
  // can come only a millisecond apart, too close to measure speed between.
  (:hasDrag)
  private const DRAG_SPEED_SAMPLE_MS = 100;
  // How long nothing must be touched before the neighbouring days are built.
  private const NEIGHBOUR_IDLE_MS = 500;
  // The graphics memory that must be free before a neighbouring day is built, in
  // screens. A day takes 0.6. The rest is for the fonts, and for the day shown
  // when its text scrolls.
  private const NEIGHBOUR_SPARE_SCREENS = 2;
  // The dots showing the day fade out after this many ticks.
  private const TICKS_BEFORE_HIDING_PAGE_INDICATOR = 25;

  private var _warning as DetailedAvalancheWarning?;
  private var _warnings as Array<DetailedAvalancheWarning>?;
  private var _isLoading as Boolean = false;
  private var _index as Number = 0;
  private var _numWarnings as Number = 0;
  private var _regionId as String;

  private var _width as Numeric?;
  private var _height as Numeric?;

  private var _headerHeight as Numeric = 0;
  private var _dangerLevelHeight as Numeric = 0;
  private var _mainContentHeight as Numeric = 0;
  private var _footerHeight as Numeric = 0;

  private var _mainContent as DetailedForecastElements?;
  // Touch dragging, see onDrag. Where the text was scrolled when the drag
  // started on it, from 0 at the top to 1 at the bottom. Null if the drag
  // didn't start on text that scrolls.
  (:hasDrag)
  private var _dragStartScrollPosition as Float? = null;
  (:hasDrag)
  private var _dragMode as Number = DRAG_MODE_NONE;
  (:hasDrag)
  private var _dragStartX as Numeric = 0;
  (:hasDrag)
  private var _dragStartY as Numeric = 0;
  (:hasDrag)
  private var _lastDragX as Numeric = 0;
  (:hasDrag)
  private var _lastDragY as Numeric = 0;
  // Whether the latest touch dragged the text. A vertical swipe then
  // doesn't change day. Not reset when the drag stops, since the swipe can
  // come after that.
  private var _isLatestTouchDraggingText as Boolean = false;
  // Where the finger was at two earlier times, at least
  // DRAG_SPEED_SAMPLE_MS apart, to measure how fast it moves sideways.
  (:hasDrag)
  private var _dragSampleX as Numeric = 0;
  (:hasDrag)
  private var _dragSampleTime as Number = 0;
  (:hasDrag)
  private var _previousDragSampleX as Numeric = 0;
  (:hasDrag)
  private var _previousDragSampleTime as Number = 0;
  // Whether the drag was claimed from its start, see onDrag.
  (:hasDrag)
  private var _isDragClaimed as Boolean = false;
  // When the finger last moved or swiped the pages sideways.
  private var _lastSidewaysDragTime as Number?;
  private var _currentElement as Number = 0;
  private var _numElements as Number?;
  // The snowpack history and mountain weather pages' texts, read once per
  // day shown, see loadTextSectionParts.
  private var _snowpackParts as Array<AvalancheUi.TextSectionPart> = [];
  private var _weatherParts as Array<AvalancheUi.TextSectionPart> = [];

  private var _pageIndicator as AvalancheUi.PageIndicator =
    new AvalancheUi.PageIndicator();
  private var _ticksBeforeAnimatePageIndicator as Number =
    TICKS_BEFORE_HIDING_PAGE_INDICATOR;

  private var _forecastElementsIndicator as
  AvalancheUi.ForecastElementsIndicator?;

  // "Faregrad 3" and its icon.
  private var _dangerLevelText as String = "";
  private var _dangerLevelWidth as Numeric = 0;
  private var _dangerLevelIcon as Ui.BitmapResource?;
  // Both on black. Null if there was no room for it: they're then drawn
  // directly.
  private var _dangerLevelBitmap as Gfx.BufferedBitmap?;

  private var _header as DetailedForecastHeader?;
  private var _footer as DetailedForecastFooter?;

  private var _isShowing as Boolean = false;
  // How far the layout has come, one step at a time for a neighbour (see
  // layoutStep).
  private var _layoutStep as Number = 0;
  private var _isLaidOut as Boolean = false;
  // Whether ticks should draw a frame even if nothing scrolled: while loading
  // or preparing pages.
  private var _needsFrames as Boolean = false;

  // The days before and after, by index, built while the user reads this one
  // (see prepareNeighbours), so changing day doesn't wait for it: building a
  // day took 100-350 ms on a fenix 8. The day moved from is kept the same
  // way, to go back to. Only on watches with a graphics memory pool.
  private var _neighbours as Dictionary<Number, DetailedForecastView> = {};
  // Set when there wasn't room for another neighbour, until the day is shown
  // again. The ones already built are kept.
  private var _isOutOfRoom as Boolean = false;
  // Set when this day is kept as a neighbour of the next one shown: onHide
  // then keeps its first page.
  private var _keepWhenHidden as Boolean = false;
  // Whether it was kept that way, until it's shown again.
  private var _isKept as Boolean = false;

  public function initialize(settings as DetailedForecastViewSettings) {
    View.initialize();

    _regionId = settings[:regionId];

    setWarning(settings[:index], settings[:warnings]);
  }

  public function onShow() {
    _isShowing = true;
    _isOutOfRoom = false;
    $.onFrameStarted();
    if (_isKept) {
      _isKept = false;
      _pageIndicator.visibilityPercent = 100;
      _ticksBeforeAnimatePageIndicator = TICKS_BEFORE_HIDING_PAGE_INDICATOR;
    }
    if (_isLaidOut) {
      // Built beforehand, or kept to go back to: starts from the top, like a
      // day built now.
      _header.onShow();
      _mainContent.onShow();
    }
  }

  // Runs every 100 ms while something is going on, see updateTicking.
  public function onTick() as Void {
    var moved = _header != null && _header.onTick();
    if (_mainContent != null && _mainContent.onTick()) {
      moved = true;
    }

    if (_ticksBeforeAnimatePageIndicator > 0) {
      _ticksBeforeAnimatePageIndicator -= 1;
      if (_ticksBeforeAnimatePageIndicator == 0) {
        Ui.animate(
          _pageIndicator,
          :visibilityPercent,
          Ui.ANIM_TYPE_EASE_OUT,
          100,
          0,
          1,
          method(:onPageIndicatorHidden)
        );
      }
    }

    if (moved || _needsFrames) {
      $.requestUpdateOnce();
    }
  }

  public function onPageIndicatorHidden() as Void {
    $.requestUpdateOnce();
  }

  // Ticks only while something scrolls by itself, loads or is being prepared.
  // A forecast that stands still used to be drawn ten times a second. Drags,
  // page animations and new data ask for their own frames, and end up here
  // after each.
  private function updateTicking() as Void {
    if (
      _needsFrames ||
      _ticksBeforeAnimatePageIndicator > 0 ||
      _header.isScrolling() ||
      _mainContent.isScrolling()
    ) {
      if (!$.hasAppTick(self)) {
        $.scheduleAppTick(self, method(:onTick), TICK_DURATION, true);
      }
    } else {
      $.cancelAppTick(self);
    }
  }

  public function onHide() {
    _isShowing = false;
    $.cancelAppTick(self);

    if (_keepWhenHidden && _isLaidOut) {
      _keepWhenHidden = false;
      _isKept = true;
      _header.onHide();
      _mainContent.park();
      _currentElement = 0;
      return;
    }
    _keepWhenHidden = false;

    releaseNeighbours();
    if (_header != null) {
      _header.onHide();
    }
    if (_mainContent != null) {
      _mainContent.onHide();
    }
    dropLayout();
  }

  // Lets go of everything built, so the next frame builds it again.
  private function dropLayout() as Void {
    _header = null;
    _dangerLevelBitmap = null;
    _mainContent = null;
    _footer = null;
    _layoutStep = 0;
    _isLaidOut = false;
    // Built again on its first page.
    _currentElement = 0;
  }

  public function onLayout(dc as Gfx.Dc) {
    while (!_isLaidOut) {
      layoutStep(dc);
    }
  }

  // Builds one part of the page: all at once when it's shown, one per frame
  // for a neighbour.
  private function layoutStep(dc as Gfx.Dc) as Void {
    if (_layoutStep == 0) {
      _width = dc.getWidth();
      _height = dc.getHeight();
      _headerHeight = _height * 0.18;
      _dangerLevelHeight = _height * 0.17;
      _mainContentHeight = _height * 0.48;
      _footerHeight = _height * 0.17;
      setupHeader(dc);
    } else if (_layoutStep == 1) {
      setupDangerLevel(dc);
    } else if (_layoutStep == 2) {
      setupMainContent(dc);
    } else {
      setupFooter(dc);
      _isLaidOut = true;
    }
    _layoutStep += 1;
  }

  // Builds the next part of this day while another is shown. False when
  // there's nothing left to build.
  public function prepareStep(dc as Gfx.Dc) as Boolean {
    if (_isLaidOut) {
      return false;
    }
    layoutStep(dc);
    return true;
  }

  // Builds the next day, then the day before, a part per frame while nothing
  // is touched. True until both are built.
  private function prepareNeighbours(dc as Gfx.Dc) as Boolean {
    if (!$.hasGraphicsPool() || _numWarnings < 2 || _isOutOfRoom) {
      return false;
    }
    if ($.isGraphicsPoolFull) {
      releaseNeighbours();
      return false;
    }

    var sinceInput = $.timeSinceInput();
    if (sinceInput != null && sinceInput < NEIGHBOUR_IDLE_MS) {
      return true;
    }

    var indexes = [
      (_index + 1) % _numWarnings,
      (_index + _numWarnings - 1) % _numWarnings,
    ];
    for (var i = 0; i < indexes.size(); i++) {
      var index = indexes[i];
      var view = _neighbours[index];
      if (view == null) {
        if (!hasRoomForNeighbour()) {
          _isOutOfRoom = true;
          return false;
        }
        _neighbours[index] = new DetailedForecastView({
          :regionId => _regionId,
          :index => index,
          :warnings => _warnings,
        });
        $.requestUpdateOnce();
        return true;
      }
      if (view.prepareStep(dc)) {
        $.requestUpdateOnce();
        return true;
      }
    }
    return false;
  }

  // The neighbouring days are worth more than the bitmaps of the list below,
  // which are only copied once, when going back.
  private function hasRoomForNeighbour() as Boolean {
    if ($.hasSpareGraphicsMemory(NEIGHBOUR_SPARE_SCREENS)) {
      return true;
    }
    $.releaseForecastListBitmaps();
    return $.hasSpareGraphicsMemory(NEIGHBOUR_SPARE_SCREENS);
  }

  // The day at index, if it's built or being built, for showing it.
  public function takeNeighbour(index as Number) as DetailedForecastView? {
    var view = _neighbours[index];
    _neighbours.remove(index);
    return view;
  }

  // Keeps this day, about to be hidden, as a neighbour of view, which is shown
  // instead.
  public function keepAsNeighbourOf(view as DetailedForecastView) as Void {
    releaseNeighbours();
    if (
      $.hasGraphicsPool() &&
      !$.isGraphicsPoolFull &&
      _isLaidOut &&
      view.getIndex() != _index
    ) {
      _keepWhenHidden = true;
      view.addNeighbour(self);
    }
  }

  public function addNeighbour(view as DetailedForecastView) as Void {
    _neighbours[view.getIndex()] = view;
  }

  public function releaseNeighbours() as Void {
    // Nothing else refers to them, so their bitmaps go with them.
    _neighbours = {};
  }

  public function getIndex() as Number {
    return _index;
  }

  public function onUpdate(dc as Gfx.Dc) as Void {
    $.onFrameStarted();
    try {
      drawFrame(dc);
    } catch (ex) {
      if (!$.hasGraphicsPool() || $.isGraphicsPoolFull) {
        throw ex;
      }
      // Most likely no graphics memory left for a font or an icon. Any other
      // exception comes again.
      $.releaseSpareBitmaps();
      dc.clearClip();
      drawFrame(dc);
    }
  }

  private function drawFrame(dc as Gfx.Dc) as Void {
    onLayout(dc);

    dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_BLACK);
    dc.clear();

    _header.draw(dc);

    var dangerLevelY0 = _headerHeight;
    if ($.DrawOutlines) {
      $.drawOutline(dc, 0, dangerLevelY0, _width, _dangerLevelHeight);
    }

    var dangerLevelX0 = (_width - _dangerLevelWidth) / 2;
    if (_dangerLevelBitmap != null) {
      dc.drawBitmap(dangerLevelX0, dangerLevelY0, _dangerLevelBitmap);
    } else {
      drawDangerLevel(dc, dangerLevelX0, dangerLevelY0);
    }

    var mainContentY0 = dangerLevelY0 + _dangerLevelHeight;
    // Before drawing, which may build the last page: the neighbours then start
    // in the next frame.
    var isPrepared = _mainContent.isPrepared();
    _mainContent.draw(dc, mainContentY0, !_isLoading);

    var footerY0 = mainContentY0 + _mainContentHeight;
    _footer.draw(dc, footerY0);

    _pageIndicator.draw(dc, _numWarnings, _index);

    _forecastElementsIndicator.draw(dc, _currentElement);

    if (_isShowing) {
      _needsFrames = _isLoading || !isPrepared || prepareNeighbours(dc);
      updateTicking();
    }
  }

  private function setupHeader(dc as Gfx.Dc) {
    var validityDate = $.getDisplayDateForWarning(_warning);

    _header = new DetailedForecastHeader({
      :dc => dc,
      :regionName => $.getCachedRegionNames(_regionId)[0],
      :validityDate => $.getHumanReadableDateText(validityDate),
      :locY => 0,
      :locX => 0,
      :width => _width,
      :height => _headerHeight,
    });
    _header.onShow();
  }

  private function setupDangerLevel(dc as Gfx.Dc) {
    var dangerLevel = _warning["dangerLevel"];
    var icon =
      $.loadResource($.getIconResourceForDangerLevel(dangerLevel)) as
      Ui.BitmapResource;

    _dangerLevelIcon = icon;
    _dangerLevelText = Lang.format("$1$ $2$", [
      $.getOrLoadResourceString("Faregrad", :Level),
      dangerLevel,
    ]);
    _dangerLevelWidth =
      dc.getTextWidthInPixels(_dangerLevelText, Gfx.FONT_MEDIUM) +
      _width * 0.02 +
      icon.getWidth();

    _dangerLevelBitmap = $.newOpaquePageBitmap(
      _dangerLevelWidth,
      _dangerLevelHeight
    );
    if (_dangerLevelBitmap != null) {
      drawDangerLevel(_dangerLevelBitmap.getDc(), 0, 0);
      _dangerLevelIcon = null;
    }
  }

  private function drawDangerLevel(
    dc as Gfx.Dc,
    x0 as Numeric,
    y0 as Numeric
  ) as Void {
    var icon = _dangerLevelIcon as Ui.BitmapResource;
    var centerY0 = y0 + _dangerLevelHeight / 2;

    dc.setColor($.colorize(_warning["dangerLevel"]), Gfx.COLOR_TRANSPARENT);
    dc.drawText(
      x0,
      centerY0,
      Gfx.FONT_MEDIUM,
      _dangerLevelText,
      Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER
    );
    dc.drawBitmap(
      x0 + _dangerLevelWidth - icon.getWidth(),
      centerY0 - icon.getHeight() / 2,
      icon
    );
  }

  private function setupMainContent(dc as Gfx.Dc) {
    _mainContent = new DetailedForecastElements({
      :dc => dc,
      :warnings => _warnings,
      :index => _index,
      :snowpackParts => _snowpackParts,
      :weatherParts => _weatherParts,
      :height => _mainContentHeight,
      :fullWidth => _width,
    });
  }

  public function setupFooter(dc as Gfx.Dc) {
    _footer = new DetailedForecastFooter({
      :dc => dc,
      :publishedTime => _warning["dangerLevel"] > 0
        ? _warning["published"]
        : null,
      :locX => 0,
      :width => _width,
      :height => _footerHeight,
      :isLoading => _isLoading,
    });
  }

  // Touch dragging. A vertical drag that starts on text that scrolls drags
  // the text, unless the text is already at the end in that direction. Other
  // vertical drags are left to the swipe, which changes day. Horizontal drags
  // move the pages of the forecast sideways. Returns whether the drag was
  // handled.
  (:hasDrag)
  public function onDrag(evt as Ui.DragEvent) as Boolean {
    var coordinates = evt.getCoordinates();
    var x = coordinates[0];
    var y = coordinates[1];
    var type = evt.getType();

    if (type == Ui.DRAG_TYPE_START) {
      $.isLatestTouchDragged = true;
      _dragMode = DRAG_MODE_UNDECIDED;
      _isLatestTouchDraggingText = false;
      _dragSampleX = x;
      _dragSampleTime = System.getTimer();
      _previousDragSampleX = x;
      _previousDragSampleTime = _dragSampleTime;
      _dragStartX = x;
      _dragStartY = y;
      _lastDragX = x;
      _lastDragY = y;

      var mainContentY0 = _headerHeight + _dangerLevelHeight;
      var isInMainContent =
        y >= mainContentY0 && y <= mainContentY0 + _mainContentHeight;
      _dragStartScrollPosition =
        _mainContent != null && isInMainContent
          ? _mainContent.getScrollPosition()
          : null;

      if (_mainContent != null) {
        _mainContent.finishAnimation();
      }
      // A drag on pages that move sideways is claimed at once: left unclaimed
      // while the direction is decided, the watch took a quick swipe right as
      // "back" when the app lagged behind, and closed the forecast.
      _isDragClaimed =
        _mainContent != null &&
        isInMainContent &&
        _mainContent.canDragSideways();
      return _isDragClaimed;
    }

    if (_mainContent == null) {
      // New data arrived during the drag (setWarning), and the pages are
      // built again in the next frame. Drop the rest of the drag.
      _dragMode = DRAG_MODE_NONE;
      return false;
    }

    if (_dragMode == DRAG_MODE_UNDECIDED) {
      decideDragMode(x, y);
    }

    var dx = x - _lastDragX;
    var dy = y - _lastDragY;
    _lastDragX = x;
    _lastDragY = y;

    var now = System.getTimer();
    if (now - _dragSampleTime >= DRAG_SPEED_SAMPLE_MS) {
      _previousDragSampleX = _dragSampleX;
      _previousDragSampleTime = _dragSampleTime;
      _dragSampleX = x;
      _dragSampleTime = now;
    }
    if (_dragMode == DRAG_MODE_TEXT) {
      _mainContent.dragBy(dy);
    } else if (_dragMode == DRAG_MODE_SIDEWAYS) {
      _mainContent.dragSidewaysBy(dx);
      _lastSidewaysDragTime = now;
    }
    $.requestUpdateOnce();

    // Lets go of a claimed drag once it turns out to be a vertical swipe, which
    // changes day. Others are only handled when dragging, so taps still work.
    var isHandled =
      (_isDragClaimed && _dragMode == DRAG_MODE_UNDECIDED) ||
      _dragMode == DRAG_MODE_TEXT ||
      _dragMode == DRAG_MODE_SIDEWAYS;
    if (type == Ui.DRAG_TYPE_STOP) {
      if (_dragMode == DRAG_MODE_SIDEWAYS) {
        _currentElement = _mainContent.releaseSidewaysDrag(
          getFlick(_previousDragSampleX - x, _width, now)
        );
      }
      _dragMode = DRAG_MODE_NONE;
    }
    return isHandled;
  }

  // Whether the latest touch dragged the text, so a vertical swipe shouldn't
  // change day.
  public function isLatestTouchDraggingText() as Boolean {
    return _isLatestTouchDraggingText;
  }

  // Whether the finger moved or swiped the pages sideways in the last ms
  // milliseconds.
  public function wasDraggedSidewaysWithin(ms as Number) as Boolean {
    var lastDrag = _lastSidewaysDragTime;
    if (lastDrag == null) {
      return false;
    }
    var elapsed = System.getTimer() - lastDrag;
    return elapsed >= 0 && elapsed < ms;
  }

  public function clearSidewaysDragTime() as Void {
    _lastSidewaysDragTime = null;
  }

  // A sideways swipe that wasn't reported as a drag, and changed page.
  public function noteSidewaysSwipe() as Void {
    if (_mainContent != null && _mainContent.canDragSideways()) {
      _lastSidewaysDragTime = System.getTimer();
    }
  }

  // 1 if the finger was flicked left, towards the next page, -1 if flicked
  // right, otherwise 0. moved is how far the finger moved left over the last
  // 100 to 200 ms, or since the start of a shorter drag, and screenSize the
  // width of the screen.
  (:hasDrag)
  private function getFlick(
    moved as Numeric,
    screenSize as Numeric,
    now as Number
  ) as Number {
    var elapsed = $.max([now - _previousDragSampleTime, 1]);
    var speed = (moved.toFloat() * 1000) / elapsed / screenSize;
    if (speed >= FLICK_SPEED) {
      return 1;
    } else if (speed <= -FLICK_SPEED) {
      return -1;
    }
    return 0;
  }

  (:hasDrag)
  private function decideDragMode(x as Numeric, y as Numeric) as Void {
    var dx = x - _dragStartX;
    var dy = y - _dragStartY;
    if (dx.abs() < DRAG_SLOP && dy.abs() < DRAG_SLOP) {
      return;
    }

    if (dx.abs() > dy.abs()) {
      _dragMode =
        _mainContent != null && _mainContent.canDragSideways()
          ? DRAG_MODE_SIDEWAYS
          : DRAG_MODE_NONE;
    } else if (
      _dragStartScrollPosition != null &&
      (dy < 0 ? _dragStartScrollPosition < 1 : _dragStartScrollPosition > 0)
    ) {
      _dragMode = DRAG_MODE_TEXT;
      _isLatestTouchDraggingText = true;
    } else {
      _dragMode = DRAG_MODE_NONE;
    }
  }

  public function goToNextVisibleElement() {
    if (_mainContent != null) {
      _currentElement = _mainContent.goToNextElement();
      $.requestUpdateOnce();
    }
  }

  public function goToPreviousVisibleElement() {
    if (_mainContent != null) {
      _currentElement = _mainContent.goToPreviousElement();
      $.requestUpdateOnce();
    }
  }

  public function setIsLoading(isLoading as Boolean) {
    if (_isLoading == isLoading) {
      return;
    }
    _isLoading = isLoading;
    if (_footer != null) {
      _footer.setIsLoading(isLoading);
    }
    if (_isShowing) {
      $.requestUpdateOnce();
    }
  }

  public function setWarning(
    index as Number,
    warnings as Array<DetailedAvalancheWarning>
  ) {
    _index = index;
    _numWarnings = warnings.size();
    _warnings = warnings;
    _warning = warnings[index];

    dropLayout();
    // Built from the warnings before these.
    releaseNeighbours();

    loadTextSectionParts();
    _numElements = $.getNumDetailedForecastElements(
      _warning,
      _snowpackParts,
      _weatherParts
    );
    _forecastElementsIndicator = new AvalancheUi.ForecastElementsIndicator(
      _numElements
    );
  }

  // Reads the texts of this day and the day before from Storage, once per
  // day shown.
  (:noLimitedBackgroundMemory)
  private function loadTextSectionParts() as Void {
    var texts = $.getDetailedWarningTexts(_regionId, _warnings, _index);
    var previousDayTexts =
      _index > 0
        ? $.getDetailedWarningTexts(_regionId, _warnings, _index - 1)
        : null;
    _snowpackParts = $.getSnowpackHistoryParts(_warning, texts);
    _weatherParts = $.getMountainWeatherParts(
      _warnings,
      _index,
      texts,
      previousDayTexts
    );
  }

  // Watches with limited background memory neither fetch nor show the texts.
  (:limitedBackgroundMemory)
  private function loadTextSectionParts() as Void {}
}
