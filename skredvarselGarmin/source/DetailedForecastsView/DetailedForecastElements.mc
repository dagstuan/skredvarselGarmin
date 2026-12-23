import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Graphics as Gfx;
using Toybox.System;

using AvalancheUi;

typedef AvalancheForecastElement as interface {
  function onShow() as Void;
  function onHide() as Void;
  // Whether it moved and needs drawing again.
  function onTick() as Boolean;
  // Whether it has text that scrolls by itself, so it needs ticks while shown.
  function isScrolling() as Boolean;
  function draw(dc as Gfx.Dc, x0 as Numeric, y0 as Numeric) as Void;
};

typedef DetailedForecastElementsSettings as {
  :dc as Gfx.Dc,
  :warnings as Array<DetailedAvalancheWarning>,
  :index as Number,
  // Read once by DetailedForecastView. Empty if there are no texts.
  :snowpackParts as Array<AvalancheUi.TextSectionPart>,
  :weatherParts as Array<AvalancheUi.TextSectionPart>,
  :locY as Numeric,
  :height as Numeric,
  :fullWidth as Numeric,
};

(:noLimitedBackgroundMemory)
function hasText(text as String?) as Boolean {
  return text != null && text.length() > 0;
}

// The snowpack history page's parts for a warning, from its texts (see
// getDetailedWarningTexts): one part, dated when the forecast was published,
// like on varsom.no. Empty if there is no snowpack history.
(:noLimitedBackgroundMemory)
function getSnowpackHistoryParts(
  warning as DetailedAvalancheWarning,
  texts as [String?, String?]?
) as Array<AvalancheUi.TextSectionPart> {
  if (texts == null || !$.hasText(texts[0])) {
    return [];
  }
  return [
    {
      :header => $.getHumanReadableDateText(
        $.parseDate(warning["published"])
      ),
      :text => texts[0] as String,
    },
  ];
}

// The mountain weather page's parts for the warning at index: that day's and
// the day before's, newest first, from their texts (see
// getDetailedWarningTexts). Empty if neither has mountain weather.
(:noLimitedBackgroundMemory)
function getMountainWeatherParts(
  warnings as Array<DetailedAvalancheWarning>,
  index as Number,
  texts as [String?, String?]?,
  previousDayTexts as [String?, String?]?
) as Array<AvalancheUi.TextSectionPart> {
  var parts = [] as Array<AvalancheUi.TextSectionPart>;
  var days = [
    [index, texts],
    [index - 1, previousDayTexts],
  ];
  for (var i = 0; i < days.size(); i++) {
    var dayTexts = days[i][1] as [String?, String?]?;
    if (dayTexts != null && $.hasText(dayTexts[1])) {
      parts.add({
        :header => $.getHumanReadableDateText(
          $.getDisplayDateForWarning(warnings[days[i][0] as Number])
        ),
        :text => dayTexts[1] as String,
      });
    }
  }
  return parts;
}

// Main text, one page per avalanche problem, then snowpack history and
// mountain weather when present.
function getNumDetailedForecastElements(
  warning as DetailedAvalancheWarning,
  snowpackParts as Array<AvalancheUi.TextSectionPart>,
  weatherParts as Array<AvalancheUi.TextSectionPart>
) as Number {
  var numElements = (warning["avalancheProblems"] as Array).size() + 1;
  if (snowpackParts.size() > 0) {
    numElements += 1;
  }
  if (weatherParts.size() > 0) {
    numElements += 1;
  }
  return numElements;
}

public class DetailedForecastElements {
  private const ANIMATION_TIME_SECONDS = 0.3;
  // How far, in pages, a page must be dragged sideways to change page,
  // unless it is flicked.
  private const DRAG_THRESHOLD = 0.25;
  // Only the visible page is built when the view is shown, so changing day
  // is quick. The other pages are built one per frame, nearest first, once
  // nothing has moved for this long: building one can take longer than a
  // frame, which would show as jank in a drag or page animation.
  private const IDLE_MS_BEFORE_BUILDING = 400;

  private var _warning as DetailedAvalancheWarning;
  private var _warnings as Array<DetailedAvalancheWarning>;
  private var _index as Number;

  private var _fullWidth as Numeric;

  private var _areaWidth as Numeric;
  private var _areaHeight as Numeric;
  private var _x0 as Numeric;

  // The pages loop. position is the horizontal scroll position in pages: 0
  // when the first page is shown, 1 for the second and so on. It follows the
  // finger when dragged, and is animated towards _target, the page being
  // moved to. Neither is wrapped around while moving, so going past the last
  // page moves on to page _numElements, which is drawn as the first page.
  // Public, so it can be animated.
  public var position as Float = 0.0;
  private var _target as Number = 0;
  private var _isAnimating as Boolean = false;
  // The page being moved to, wrapped around.
  private var _currentPage as Number = 0;
  private var _numElements as Number;

  // Built when first needed, see getElement.
  private var _elements as Array<AvalancheForecastElement?>;
  private var _snowpackParts as Array<AvalancheUi.TextSectionPart>;
  private var _weatherParts as Array<AvalancheUi.TextSectionPart>;
  // When the pages or the text were last moved by the user.
  private var _lastMoveTime as Number = System.getTimer();

  private var _seeFullForecastText as String =
    $.getForecastLanguage() == 1
      ? "Se komplett varsel på varsom.no"
      : "See complete forecast at varsom.no";

  public function initialize(settings as DetailedForecastElementsSettings) {
    _warnings = settings[:warnings];
    _index = settings[:index];
    _warning = _warnings[_index];
    _fullWidth = settings[:fullWidth];

    _areaWidth = Math.ceil(_fullWidth * 0.84);
    _areaHeight = settings[:height];
    _x0 = _fullWidth / 2 - _areaWidth / 2;

    _snowpackParts = settings[:snowpackParts];
    _weatherParts = settings[:weatherParts];
    _numElements = $.getNumDetailedForecastElements(
      _warning,
      _snowpackParts,
      _weatherParts
    );
    _elements = new [_numElements];
    getElement(settings[:dc], _currentPage);
  }

  public function onHide() {
    for (var i = 0; i < _elements.size(); i++) {
      if (_elements[i] != null) {
        _elements[i].onHide();
        _elements[i] = null;
      }
    }
  }

  // The pages opened again (see park): from the top, like when built.
  public function onShow() as Void {
    _lastMoveTime = System.getTimer();
    _isAnimating = false;
    _target = _currentPage;
    position = _currentPage.toFloat();
    var element = _elements[_currentPage];
    if (element != null) {
      element.onShow();
    }
  }

  // Goes back to the first page and lets go of the others, to be kept while
  // another day is shown: a day always opens on its first page.
  public function park() as Void {
    finishAnimation();
    _isAnimating = false;
    _currentPage = 0;
    _target = 0;
    position = 0.0;
    for (var i = 0; i < _elements.size(); i++) {
      var element = _elements[i];
      if (element != null) {
        element.onHide();
        if (i > 0) {
          _elements[i] = null;
        } else if (element has :trim) {
          element.trim();
        }
      }
    }
  }

  // Whether something moved and needs drawing again. Only the page shown
  // scrolls, so the others don't get ticks.
  public function onTick() as Boolean {
    var element = _elements[_currentPage];
    return element != null && element.onTick();
  }

  // Whether the page shown needs ticks to scroll.
  public function isScrolling() as Boolean {
    var element = _elements[_currentPage];
    return element != null && element.isScrolling();
  }

  // Whether all pages are built, so drawing again would show the same.
  public function isPrepared() as Boolean {
    if (_isAnimating || isMoving()) {
      return false;
    }
    for (var i = 0; i < _elements.size(); i++) {
      if (_elements[i] == null) {
        return false;
      }
    }
    return true;
  }

  // Whether nothing has moved for so long that there's time to build pages.
  private function isIdle() as Boolean {
    var elapsed = System.getTimer() - _lastMoveTime;
    return (
      !_isAnimating &&
      !isMoving() &&
      (elapsed < 0 || elapsed >= IDLE_MS_BEFORE_BUILDING)
    );
  }

  // Each of these returns the page being moved to.
  public function goToNextElement() as Number {
    finishAnimation();
    return goToElement(_target + 1);
  }

  public function goToPreviousElement() as Number {
    finishAnimation();
    return goToElement(_target - 1);
  }

  // Touch dragging sideways: true if there are other pages to drag to.
  public function canDragSideways() as Boolean {
    return _numElements > 1;
  }

  // Moves the pages by dx with the finger, at most one page either way.
  public function dragSidewaysBy(dx as Numeric) as Void {
    _lastMoveTime = System.getTimer();
    position = $.clamp(
      position - dx.toFloat() / _fullWidth,
      _target - 1,
      _target + 1
    );
  }

  // Moves to the page dragged towards if it was dragged far enough or
  // flicked the same way, otherwise back to the current page. flick is 1 if
  // flicked towards the next page, -1 towards the previous, otherwise 0.
  public function releaseSidewaysDrag(flick as Number) as Number {
    var dragged = position - _target;
    if (dragged >= DRAG_THRESHOLD || (flick > 0 && dragged > 0)) {
      return goToNextElement();
    } else if (dragged <= -DRAG_THRESHOLD || (flick < 0 && dragged < 0)) {
      return goToPreviousElement();
    }
    animateToTarget();
    return _currentPage;
  }

  // Finishes a running page animation at once, so a drag can start from a
  // page at rest.
  public function finishAnimation() as Void {
    _lastMoveTime = System.getTimer();
    if (_isAnimating && Ui has :cancelAllAnimations) {
      Ui.cancelAllAnimations();
    }
  }

  // True while the pages are dragged or animated.
  private function isMoving() as Boolean {
    return position != _target.toFloat();
  }

  // For dragging the visible element's text on touch screens. Null if it
  // has no text that scrolls, otherwise how far it is scrolled, from 0 at the
  // top to 1 at the bottom.
  public function getScrollPosition() as Float? {
    var element = _elements[_currentPage];
    if (!isMoving() && element != null && element has :getScrollPosition) {
      return element.getScrollPosition();
    }
    return null;
  }

  // Moves the visible element's text by dy, and pauses its auto scroll for a
  // while.
  public function dragBy(dy as Numeric) as Void {
    _lastMoveTime = System.getTimer();
    var element = _elements[_currentPage];
    if (element != null && element has :dragBy) {
      element.dragBy(dy);
    }
  }

  private function goToElement(target as Number) as Number {
    if (_numElements < 2) {
      return _currentPage;
    }

    var newPage = ((target % _numElements) + _numElements) % _numElements;
    if (newPage != _currentPage) {
      var prevElement = _elements[_currentPage];
      if (prevElement != null) {
        prevElement.onHide();
      }
      var newElement = _elements[newPage];
      if (newElement != null) {
        newElement.onShow();
      }
    }

    _target = target;
    _currentPage = newPage;
    animateToTarget();
    return _currentPage;
  }

  private function animateToTarget() as Void {
    _isAnimating = true;
    Ui.animate(
      self,
      :position,
      Ui.ANIM_TYPE_EASE_OUT,
      position,
      _target,
      ANIMATION_TIME_SECONDS,
      method(:onAnimationComplete)
    );
  }

  // Wraps the position back around once at rest.
  public function onAnimationComplete() as Void {
    _isAnimating = false;
    _lastMoveTime = System.getTimer();
    if (!isMoving()) {
      _target = _currentPage;
      position = _currentPage.toFloat();
      trimHiddenPages();
    }
    $.requestUpdateOnce();
  }

  // Lets go of what hidden pages only need when scrolled: they open from the
  // top.
  private function trimHiddenPages() as Void {
    for (var i = 0; i < _elements.size(); i++) {
      var element = _elements[i];
      if (i != _currentPage && element != null && element has :trim) {
        element.trim();
      }
    }
  }

  // The page at index, built if it isn't yet. The current page is shown
  // when built.
  private function getElement(
    dc as Gfx.Dc,
    index as Number
  ) as AvalancheForecastElement {
    var element = _elements[index];
    if (element != null) {
      return element;
    }

    var avalancheProblems = _warning["avalancheProblems"] as Array;
    var numProblems = avalancheProblems.size();
    if (index == 0) {
      element = new AvalancheUi.MainText({
        :dc => dc,
        :text => getMainText(),
        :emergencyWarning => _warning["emergencyWarning"],
        :width => _areaWidth,
        :height => _areaHeight,
      });
    } else if (index <= numProblems) {
      element = new AvalancheUi.AvalancheProblemUi({
        :dc => dc,
        :problem => avalancheProblems[index - 1],
        :width => _areaWidth,
        :height => _areaHeight,
      });
    } else {
      // Snowpack history comes before mountain weather, when there is any.
      element = createTextElement(
        dc,
        index == numProblems + 1 && _snowpackParts.size() > 0
      );
    }

    _elements[index] = element;
    if (index == _currentPage) {
      element.onShow();
    }
    return element;
  }

  // The snowpack history page, or the mountain weather page.
  (:noLimitedBackgroundMemory)
  private function createTextElement(
    dc as Gfx.Dc,
    isSnowpackHistory as Boolean
  ) as AvalancheForecastElement {
    return new AvalancheUi.TextSection({
      :dc => dc,
      :title => isSnowpackHistory
        ? $.getOrLoadResourceString("Snødekkehistorikk", :SnowpackHistory)
        : $.getOrLoadResourceString("Fjellvær", :MountainWeather),
      :parts => isSnowpackHistory ? _snowpackParts : _weatherParts,
      :width => _areaWidth,
      :height => _areaHeight,
    });
  }

  // Never called: these watches have no text pages.
  (:limitedBackgroundMemory)
  private function createTextElement(
    dc as Gfx.Dc,
    isSnowpackHistory as Boolean
  ) as AvalancheForecastElement {
    throw new SkredvarselGarminException("No text pages on this watch.");
  }

  // Builds the page nearest the current one that isn't built yet, the next
  // before the previous, and asks for the next frame at once.
  private function buildNearestPage(dc as Gfx.Dc) as Void {
    $.requestUpdateOnce();
    for (var distance = 1; distance <= _numElements / 2; distance++) {
      var next = (_currentPage + distance) % _numElements;
      if (_elements[next] == null) {
        getElement(dc, next);
        return;
      }
      var previous =
        (_currentPage - distance + _numElements * distance) % _numElements;
      if (_elements[previous] == null) {
        getElement(dc, previous);
        return;
      }
    }
  }

  public function draw(dc as Gfx.Dc, y0 as Numeric, prepareOffscreen as Boolean) {
    if ($.DrawOutlines) {
      $.drawOutline(dc, _x0, y0, _areaWidth, _areaHeight);
    }

    // Draws the pages that are on screen, in pages from the position,
    // wrapped around so the last page is next to the first.
    var half = _numElements / 2.0;
    for (var i = 0; i < _numElements; i++) {
      var pagesAway = i - position;
      while (pagesAway > half) {
        pagesAway -= _numElements;
      }
      while (pagesAway <= -half) {
        pagesAway += _numElements;
      }
      if (pagesAway.abs() < 1) {
        getElement(dc, i).draw(dc, _x0 + pagesAway * _fullWidth, y0);
      }
    }

    if (prepareOffscreen && isIdle() && !isPrepared()) {
      buildNearestPage(dc);
    }
  }

  function getMainText() as String {
    var text = _warning["mainText"] as String?;
    var mainText = text != null ? text : "";

    // Remove all spaces from the end.
    var length = mainText.length();
    while (mainText.substring(length - 1, length).equals(" ")) {
      mainText = mainText.substring(0, length - 1);
      length = mainText.length();
    }

    if (length == 0) {
      return $.getOrLoadResourceString(
        "Ingen varseltekst tilgjengelig.",
        :NoForecastText
      );
    }

    // Add a dot if it's not there in the main text.
    var lastChar = mainText.substring(length - 1, length);

    mainText = Lang.format("$1$$2$", [
      mainText,
      lastChar.equals(".") || lastChar.equals("!") || lastChar.equals("?")
        ? ""
        : ".",
    ]);

    if (!_warning["isTendency"] && _warning["dangerLevel"] > 0) {
      mainText = Lang.format("$1$ $2$", [mainText, _seeFullForecastText]);
    }

    return mainText;
  }
}
