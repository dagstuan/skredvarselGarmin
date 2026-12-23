import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.System;

// When a redraw was asked for that onUpdate hasn't drawn yet, or null.
var updateRequestedAt as Number?;

// An enum, since a global constant takes memory in the glance and background
// processes too.
enum FrameTimes {
  // Ask again if a redraw hasn't come after this long, in case it was lost
  // while something else covered the view.
  UPDATE_REQUEST_LOST_MS = 500,
  // How long nothing must be touched before idle work runs: a slide takes
  // 0.3 s.
  IDLE_WORK_MS = 600,
  IDLE_WORK_GAP_MS = 100,
}

// Asks for a redraw unless one is already waiting. Drag events come 60-110
// times a second, faster than the watch draws frames (about 22 a second on a
// fenix 8), and asking for a redraw on each made a backlog that grew the
// longer a drag went on. Views that use this call onFrameStarted first in
// onUpdate and in onShow.
function requestUpdateOnce() as Void {
  var now = System.getTimer();
  var requestedAt = $.updateRequestedAt;
  if (requestedAt != null) {
    var elapsed = now - requestedAt;
    if (elapsed >= 0 && elapsed < UPDATE_REQUEST_LOST_MS) {
      return;
    }
  }
  $.updateRequestedAt = now;
  Ui.requestUpdate();
}

function onFrameStarted() as Void {
  $.updateRequestedAt = null;
}

// When a button was last pressed or the screen touched, or a page opened.
var lastInputTime as Number?;
// Work waiting for the user to stop, see runWhenIdle.
var idleQueue as Array<Method() as Void> = [];

function noteUserInput() as Void {
  $.lastInputTime = System.getTimer();
}

// How long since the last input, or null if there's been none (or it was so
// long ago that System.getTimer has rolled over).
function timeSinceInput() as Number? {
  var inputTime = $.lastInputTime;
  if (inputTime == null) {
    return null;
  }
  var elapsed = System.getTimer() - inputTime;
  return elapsed >= 0 ? elapsed : null;
}

function timeUntilIdle() as Number {
  var elapsed = $.timeSinceInput();
  return elapsed == null || elapsed >= IDLE_WORK_MS
    ? 0
    : IDLE_WORK_MS - elapsed;
}

// Runs task now if nothing has been touched for IDLE_WORK_MS, otherwise once
// that's the case. For Storage work that comes in on its own, like storing a
// fetched forecast or a GPS fix: it can take several hundred ms on a fenix 8,
// and dropped frames when it came in the middle of a swipe or a slide.
function runWhenIdle(task as Method() as Void) as Void {
  if ($.idleQueue.size() == 0 && $.timeUntilIdle() == 0) {
    task.invoke();
    return;
  }
  $.idleQueue.add(task);
  if (!$.hasAppTick(:idleWork)) {
    $.scheduleIdleWork();
  }
}

function scheduleIdleWork() as Void {
  var wait = $.timeUntilIdle();
  $.scheduleAppTick(
    :idleWork,
    new Lang.Method($, :runIdleWork),
    wait > IDLE_WORK_GAP_MS ? wait : IDLE_WORK_GAP_MS,
    false
  );
}

// Runs one waiting task, or waits longer if there's been input since.
function runIdleWork() as Void {
  if ($.timeUntilIdle() == 0 && $.idleQueue.size() > 0) {
    var task = $.idleQueue[0];
    $.idleQueue = $.idleQueue.slice(1, null);
    task.invoke();
  }
  if ($.idleQueue.size() > 0) {
    $.scheduleIdleWork();
  }
}
