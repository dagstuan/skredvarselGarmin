import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.System;
using Toybox.Time;
using Toybox.Timer;

using AvalancheUi;

// True if the latest touch was reported as a drag. Sideways swipes are then
// ignored, since DetailedForecastView.onDrag moves the pages.
var isLatestTouchDragged as Boolean = false;

// [region id, name] of the region last shown, so changing day doesn't load
// the region names resource again.
var detailedForecastRegionName as [String, String]?;

function getDetailedForecastRegionName(regionId as String) as String {
  var cached = $.detailedForecastRegionName;
  if (cached == null || !cached[0].equals(regionId)) {
    cached = [regionId, $.getRegionName(regionId)];
    $.detailedForecastRegionName = cached;
  }
  return cached[1];
}

typedef DetailedForecastViewSettings as {
  :regionId as String,
  :index as Number,
  :warnings as Array<DetailedAvalancheWarning>,
  :fetchedTime as Time.Moment,
};

class DetailedForecastView extends Ui.View {
  private const TICK_DURATION = 100;

  private enum DragMode {
    DRAG_MODE_NONE,
    DRAG_MODE_UNDECIDED,
    DRAG_MODE_TEXT,
    DRAG_MODE_SIDEWAYS,
  }
  // Movement before a drag counts as horizontal or vertical.
  private const DRAG_SLOP = 8;
  // Releasing a sideways drag at least this fast, in screens per second,
  // flicks to the next or previous page, even if it wasn't dragged far
  // enough.
  private const FLICK_SPEED = 1.5;
  // The speed of a drag is measured over at least this long. Drag events
  // can come only a millisecond apart, too close to measure speed between.
  private const DRAG_SPEED_SAMPLE_MS = 100;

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
  private var _dragStartScrollPosition as Float? = null;
  private var _dragMode as Number = DRAG_MODE_NONE;
  private var _dragStartX as Numeric = 0;
  private var _dragStartY as Numeric = 0;
  private var _lastDragX as Numeric = 0;
  private var _lastDragY as Numeric = 0;
  // Whether the latest touch dragged the text. A vertical swipe then
  // doesn't change day. Not reset when the drag stops, since the swipe can
  // come after that.
  private var _isLatestTouchDraggingText as Boolean = false;
  // Where the finger was at two earlier times, at least
  // DRAG_SPEED_SAMPLE_MS apart, to measure how fast it moves sideways.
  private var _dragSampleX as Numeric = 0;
  private var _dragSampleTime as Number = 0;
  private var _previousDragSampleX as Numeric = 0;
  private var _previousDragSampleTime as Number = 0;
  private var _currentElement as Number = 0;
  private var _numElements as Number?;
  // The snowpack history and mountain weather pages' texts, read once per
  // day shown, see loadTextSectionParts.
  private var _snowpackParts as Array<AvalancheUi.TextSectionPart> = [];
  private var _weatherParts as Array<AvalancheUi.TextSectionPart> = [];

  private var _pageIndicator as AvalancheUi.PageIndicator =
    new AvalancheUi.PageIndicator();
  private var _ticksBeforeAnimatePageIndicator = 25;

  private var _forecastElementsIndicator as
  AvalancheUi.ForecastElementsIndicator?;

  private var _dangerLevelBitmap as Gfx.BufferedBitmap?;
  private var _dangerLevelBitmapWidth as Numeric?;

  private var _header as DetailedForecastHeader?;
  private var _footer as DetailedForecastFooter?;

  private var _updateTimer as Timer.Timer?;

  public function initialize(settings as DetailedForecastViewSettings) {
    View.initialize();

    _regionId = settings[:regionId];

    setWarning(settings[:index], settings[:warnings], settings[:fetchedTime]);
  }

  public function onShow() {
    _updateTimer = new Timer.Timer();
    _updateTimer.start(method(:onTick), TICK_DURATION /* ms */, true);
  }

  public function onTick() as Void {
    if (_header != null) {
      _header.onTick();
    }
    if (_footer != null) {
      _footer.onTick();
    }
    if (_mainContent != null) {
      _mainContent.onTick();
    }

    if (_ticksBeforeAnimatePageIndicator > 0) {
      _ticksBeforeAnimatePageIndicator -= 1;
    }

    if (_ticksBeforeAnimatePageIndicator == 0) {
      Ui.animate(
        _pageIndicator,
        :visibilityPercent,
        Ui.ANIM_TYPE_EASE_OUT,
        100,
        0,
        1,
        null
      );
      _ticksBeforeAnimatePageIndicator = -1;
    }

    Ui.requestUpdate();
  }

  public function onHide() {
    if (_updateTimer != null) {
      _updateTimer.stop();
      _updateTimer = null;
    }
    if (_header != null) {
      _header.onHide();
      _header = null;
    }
    if (_mainContent != null) {
      _mainContent.onHide();
      _mainContent = null;
    }

    _footer = null;
    _dangerLevelBitmap = null;
  }

  public function onLayout(dc as Gfx.Dc) {
    _width = dc.getWidth();
    _height = dc.getHeight();

    _headerHeight = _height * 0.18;
    setupHeader(dc);

    _dangerLevelHeight = _height * 0.17; // 20% of screen
    setupDangerLevel(dc);

    _mainContentHeight = _height * 0.48;
    setupMainContent(dc);

    _footerHeight = _height * 0.17; // 15% of screen
    setupFooter(dc);
  }

  public function onUpdate(dc as Gfx.Dc) as Void {
    if (
      _header == null ||
      _dangerLevelBitmap == null ||
      _mainContent == null ||
      _footer == null
    ) {
      onLayout(dc);
    }

    dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_BLACK);
    dc.clear();

    _header.draw(dc);

    var dangerLevelY0 = _headerHeight;
    if ($.DrawOutlines) {
      $.drawOutline(dc, 0, dangerLevelY0, _width, _dangerLevelHeight);
    }

    dc.drawBitmap(
      _width / 2 - _dangerLevelBitmapWidth / 2,
      dangerLevelY0,
      _dangerLevelBitmap
    );

    var mainContentY0 = dangerLevelY0 + _dangerLevelHeight;
    _mainContent.draw(dc, mainContentY0);

    var footerY0 = mainContentY0 + _mainContentHeight;
    _footer.draw(dc, footerY0);

    _pageIndicator.draw(dc, _numWarnings, _index);

    _forecastElementsIndicator.draw(dc, _currentElement);
  }

  private function setupHeader(dc as Gfx.Dc) {
    var validityDate = $.getDisplayDateForWarning(_warning);

    _header = new DetailedForecastHeader({
      :dc => dc,
      :regionName => $.getDetailedForecastRegionName(_regionId),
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
    var font = Gfx.FONT_MEDIUM;
    var paddingBetween = _width * 0.02;
    var iconResource = $.getIconResourceForDangerLevel(dangerLevel);
    var icon = WatchUi.loadResource(iconResource);
    var iconWidth = icon.getWidth();
    var iconHeight = icon.getHeight();

    var levelText = $.getOrLoadResourceString("Faregrad", :Level);
    var text = Lang.format("$1$ $2$", [levelText, dangerLevel]);

    var textWidth = dc.getTextWidthInPixels(text, font);
    var centerY0 = _dangerLevelHeight / 2;

    _dangerLevelBitmapWidth = iconWidth + paddingBetween + textWidth;
    _dangerLevelBitmap = $.newBufferedBitmap({
      :width => _dangerLevelBitmapWidth.toNumber(),
      :height => _dangerLevelHeight.toNumber(),
    });
    var bufferedDc = _dangerLevelBitmap.getDc();

    var color = colorize(_warning["dangerLevel"]);
    bufferedDc.setColor(color, Gfx.COLOR_TRANSPARENT);
    bufferedDc.drawText(
      0,
      centerY0,
      font,
      text,
      Gfx.TEXT_JUSTIFY_LEFT | Gfx.TEXT_JUSTIFY_VCENTER
    );
    bufferedDc.drawBitmap(
      textWidth + paddingBetween,
      centerY0 - iconHeight / 2,
      icon
    );
  }

  private function setupMainContent(dc as Gfx.Dc) {
    _mainContent = new DetailedForecastElements({
      :dc => dc,
      :regionId => _regionId,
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
      return false;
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
    }
    Ui.requestUpdate();

    // Only handled when dragging, so taps still work.
    var isHandled =
      _dragMode == DRAG_MODE_TEXT || _dragMode == DRAG_MODE_SIDEWAYS;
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

  // 1 if the finger was flicked left, towards the next page, -1 if flicked
  // right, otherwise 0. moved is how far the finger moved left over the last
  // 100 to 200 ms, or since the start of a shorter drag, and screenSize the
  // width of the screen.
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
    }
  }

  public function goToPreviousVisibleElement() {
    if (_mainContent != null) {
      _currentElement = _mainContent.goToPreviousElement();
    }
  }

  public function setIsLoading(isLoading as Boolean) {
    _isLoading = isLoading;
    if (_footer != null) {
      _footer.onUpdate(
        isLoading,
        _warning["dangerLevel"] > 0 ? _warning["published"] : null
      );
    }
  }

  public function setWarning(
    index as Number,
    warnings as Array<DetailedAvalancheWarning>,
    fetchedTime as Time.Moment
  ) {
    _index = index;
    _numWarnings = warnings.size();
    _warnings = warnings;
    _warning = warnings[index];

    _header = null;
    _dangerLevelBitmap = null;
    _dangerLevelBitmapWidth = null;
    _mainContent = null;
    _footer = null;

    loadTextSectionParts();
    _numElements = $.getNumDetailedForecastElements(
      _warning,
      _snowpackParts,
      _weatherParts
    );
    _forecastElementsIndicator = new AvalancheUi.ForecastElementsIndicator(
      _numElements
    );

    _currentElement = 0;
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
