import Toybox.Lang;

using Toybox.System;
using Toybox.Timer;

// One native timer for everything in the app that runs later or repeatedly.
// An app may have only three timers, and views, the forecast list, the startup
// work and the idle work each had or need one. During a slide, two views are
// even alive at once. It's armed only for the next deadline, so the watch can
// sleep while nothing is scheduled. From Værvarsel.
typedef AppTickKey as Symbol or Object;

class AppTickTask {
  public var callback as Method() as Void;
  public var deadline as Number;
  // 0 for tasks that run once.
  public var interval as Number;

  public function initialize(
    task as Method() as Void,
    delay as Number,
    repeats as Boolean
  ) {
    callback = task;
    deadline = System.getTimer() + delay;
    interval = repeats ? delay : 0;
  }
}

var appTickTasks as Dictionary<AppTickKey, AppTickTask> = {};
var appTickTimer as Timer.Timer?;
var appTickArmedFor as Number?;
var appTickDispatching as Boolean = false;

// Runs callback after delay ms, and then every delay ms if repeats. Replaces
// what was scheduled under the same key.
function scheduleAppTick(
  key as AppTickKey,
  callback as Method() as Void,
  delay as Number,
  repeats as Boolean
) as Void {
  $.appTickTasks[key] = new AppTickTask(callback, delay, repeats);
  $.armAppTick();
}

function hasAppTick(key as AppTickKey) as Boolean {
  return $.appTickTasks.hasKey(key);
}

function cancelAppTick(key as AppTickKey) as Void {
  if ($.hasAppTick(key)) {
    $.appTickTasks.remove(key);
    $.armAppTick();
  }
}

// The key of the task due first. Compares times relative to now, so deadlines
// can cross System.getTimer's rollover.
function nextAppTick(now as Number) as AppTickKey? {
  var next = null as AppTickKey?;
  var shortest = 0;
  var keys = $.appTickTasks.keys();
  for (var i = 0; i < keys.size(); i++) {
    var wait = $.appTickTasks[keys[i]].deadline - now;
    if (next == null || wait < shortest) {
      next = keys[i];
      shortest = wait;
    }
  }
  return next;
}

function armAppTick() as Void {
  if ($.appTickDispatching) {
    // Armed when the running task is done.
    return;
  }
  var now = System.getTimer();
  var key = $.nextAppTick(now);
  var deadline = key != null ? $.appTickTasks[key].deadline : null;
  if (deadline == $.appTickArmedFor) {
    return;
  }

  var timer = $.appTickTimer;
  if (timer != null && $.appTickArmedFor != null) {
    timer.stop();
  }
  if (deadline != null) {
    if (timer == null) {
      timer = new Timer.Timer();
      $.appTickTimer = timer;
    }
    // Timers can't run more often than every 50 ms.
    var wait = deadline - now;
    timer.start(new Lang.Method($, :onAppTick), wait < 50 ? 50 : wait, false);
  }
  $.appTickArmedFor = deadline;
}

function onAppTick() as Void {
  var timer = $.appTickTimer;
  if (timer != null) {
    timer.stop();
  }
  $.appTickArmedFor = null;

  var now = System.getTimer();
  var key = $.nextAppTick(now);
  if (key != null) {
    var task = $.appTickTasks[key];
    if (task.deadline - now <= 0) {
      // One task per timer event, so heavy work gets separate watchdog budgets
      // and input is handled in between.
      if (task.interval > 0) {
        task.deadline = now + task.interval;
      } else {
        $.appTickTasks.remove(key);
      }
      $.appTickDispatching = true;
      try {
        task.callback.invoke();
      } finally {
        $.appTickDispatching = false;
        $.armAppTick();
      }
      return;
    }
  }
  $.armAppTick();
}
