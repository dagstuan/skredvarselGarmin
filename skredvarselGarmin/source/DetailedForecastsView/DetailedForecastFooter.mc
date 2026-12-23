import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.Time;
using Toybox.WatchUi as Ui;

typedef DetailedForecastFooterSettings as {
  :dc as Gfx.Dc,
  :publishedTime as String?,
  :locX as Numeric,
  :width as Numeric,
  :height as Numeric,
  :isLoading as Boolean,
};

// When the forecast was published, or a spinner while it's fetched again.
public class DetailedForecastFooter {
  private const ICON_GAP = 5;

  private var _publishedText as String?;
  private var _locX as Numeric;
  private var _width as Numeric;
  private var _height as Numeric;

  private var _font = Gfx.FONT_XTINY;
  private var _fontHeight as Number = Gfx.getFontHeight(_font);

  private var _updatedIcon as Ui.BitmapResource?;
  // The icon and the time on black. Null if there was no room for it: they're
  // then drawn directly.
  private var _bitmap as Gfx.BufferedBitmap?;
  private var _contentWidth as Number = 0;
  private var _contentHeight as Number = 0;

  private var _isLoading as Boolean;
  private var _loadingSpinner as AvalancheUi.LoadingSpinner?;

  private var _deviceScreenWidth as Number = $.getDeviceScreenWidth();

  public function initialize(settings as DetailedForecastFooterSettings) {
    _locX = settings[:locX];
    _width = settings[:width];
    _height = settings[:height];
    _isLoading = settings[:isLoading];

    if (settings[:publishedTime] != null) {
      setupPublishedTime(settings[:dc], settings[:publishedTime]);
    }
  }

  private function setupPublishedTime(
    dc as Gfx.Dc,
    publishedTime as String
  ) as Void {
    var icon =
      Ui.loadResource($.Rez.Drawables.UpdatedIcon) as Ui.BitmapResource;
    _updatedIcon = icon;

    var publishedMoment = $.parseDate(publishedTime);
    var text = Lang.format("$1$ $2$", [
      $.getHumanReadableDateText(publishedMoment),
      $.getFormattedTimestamp(publishedMoment),
    ]);
    _publishedText = text;

    var textDimensions = dc.getTextDimensions(text, _font);
    _contentWidth = icon.getWidth() + ICON_GAP + textDimensions[0];
    _contentHeight = $.max([textDimensions[1], icon.getHeight()]);

    _bitmap = $.newOpaquePageBitmap(_contentWidth, _contentHeight);
    if (_bitmap != null) {
      drawPublishedTime(_bitmap.getDc(), 0, 0);
      _updatedIcon = null;
    }
  }

  private function drawPublishedTime(
    dc as Gfx.Dc,
    x0 as Numeric,
    y0 as Numeric
  ) as Void {
    var icon = _updatedIcon as Ui.BitmapResource;
    var centerY = y0 + _contentHeight / 2.0;

    dc.drawBitmap(x0, centerY - icon.getHeight() / 2.0, icon);

    dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_TRANSPARENT);
    dc.drawText(
      x0 + icon.getWidth() + ICON_GAP,
      centerY - _fontHeight / 2.0,
      _font,
      _publishedText,
      Gfx.TEXT_JUSTIFY_LEFT
    );
  }

  public function draw(dc as Gfx.Dc, y0 as Numeric) {
    if (_isLoading) {
      if (_loadingSpinner == null) {
        _loadingSpinner = new AvalancheUi.LoadingSpinner({
          :locX => _locX + _width / 2.0,
          :locY => y0 + _height / 2.0,
          :radius => _fontHeight / 2.0,
        });
      }

      _loadingSpinner.draw(dc);
      return;
    }

    if (_publishedText == null) {
      return;
    }

    var contentX0 = _locX + _width / 2.0 - _contentWidth / 2.0;
    var contentY0 = _deviceScreenWidth > 240 ? y0 + _contentHeight / 2.0 : y0;
    if (_bitmap != null) {
      dc.drawBitmap(contentX0, contentY0, _bitmap);
    } else {
      drawPublishedTime(dc, contentX0, contentY0);
    }
  }

  // The time shown doesn't change: a forecast that is published again gets a
  // new footer (see DetailedForecastView.setWarning).
  public function setIsLoading(isLoading as Boolean) as Void {
    _isLoading = isLoading;
    if (!isLoading) {
      _loadingSpinner = null;
    }
  }
}
