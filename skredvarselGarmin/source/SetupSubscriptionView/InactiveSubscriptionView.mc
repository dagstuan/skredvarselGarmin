import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.WatchUi as Ui;
using Toybox.Timer;
using Toybox.Communications as Comm;

// This view is for when we have the watch in the database, but
// the watch is not subscribed.
class InactiveSubscriptionView extends Ui.View {
  private var _textArea as Ui.Drawable?;
  private var _checkSubscriptionTimer as Timer.Timer?;
  private var _numRetries as Number = 0;
  private var _maxRetries = 120;

  function initialize() {
    View.initialize();
    startTimer();

    Comm.openWebPage(
      $.getOrLoadResourceString($.FrontendBaseUrl, :FrontendUrl) +
        "/subscribe",
      null,
      null
    );
  }

  function onLayout(dc as Gfx.Dc) {
    var text = $.getOrLoadResourceString(
      "Gå til skredvarsel.app på mobil for å tegne abonnement til appen.",
      :SeenWatchInactiveSubscription
    );

    _textArea = $.newCenteredText(dc, text, [
      Gfx.FONT_MEDIUM,
      Gfx.FONT_SMALL,
      Gfx.FONT_XTINY,
    ]);
  }

  function onUpdate(dc as Gfx.Dc) {
    dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_BLACK);
    dc.clear();
    if (_textArea != null) {
      _textArea.draw(dc);
    }
  }

  function onHide() {
    if (_checkSubscriptionTimer != null) {
      _checkSubscriptionTimer.stop();
    }

    _checkSubscriptionTimer = null;
  }

  function startTimer() {
    if (_checkSubscriptionTimer == null) {
      _checkSubscriptionTimer = new Timer.Timer();
    }

    _checkSubscriptionTimer.start(
      method(:onTimerTrigged),
      5000 /* ms */,
      false
    );
  }

  function onTimerTrigged() as Void {
    $.makeGetRequestWithAuthorization(
      $.ApiBaseUrl + "/watch/checkSubscription",
      method(:onCheckSubscriptionResponse)
    );
  }

  function onCheckSubscriptionResponse(
    responseCode as Number,
    data as WebRequestCallbackData
  ) as Void {
    if (responseCode == 200) {
      $.setHasSubscriptionAndSwitchToInitialView();
    } else if (responseCode == 401) {
      _numRetries += 1;
      if (_numRetries >= _maxRetries) {
        $.switchedToFailedSubscriptionSetupView();
      } else {
        startTimer();
      }
    }
  }
}
