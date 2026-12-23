import Toybox.Lang;

using Toybox.Communications;
using Toybox.System;

var commandQueue as CommandExecutor? = null;

class CommandExecutor {
  private var _head as WebRequestCommand?;
  private var _tail as WebRequestCommand?;

  function initialize() {
    _head = null;
    _tail = null;
  }

  function addCommand(path, storageKey, callback, highPriority as Boolean) {
    var command = new WebRequestCommand(
      path,
      storageKey,
      callback,
      highPriority
    );

    command._queue = self;

    if (_head == null) {
      _head = command;
      _tail = command;

      command.start();
    } else if (highPriority) {
      // Keep the active request first and preserve FIFO within each priority.
      var previous = _head;
      while (previous._next != null && previous._next.highPriority) {
        previous = previous._next;
      }
      command._next = previous._next;
      previous._next = command;
      if (command._next == null) {
        _tail = command;
      }
    } else {
      _tail._next = command;
      _tail = command;
    }
  }

  function finishCommand() {
    // remove the front item in the queue
    var head = _head;
    _head = head._next;
    head = null;

    // now _head is null or references the next command
    if (_head == null) {
      _tail = null;
    } else {
      _head.start();
    }
  }
}

// Handles an answer once the user isn't touching the screen. Storing a forecast
// can take a few hundred ms on a fenix 8, and dropped frames when the answer
// came in the middle of a swipe or a slide. Not used by the background process
// and the widget, which don't queue their requests.
class QueuedWebRequestDelegate extends WebRequestDelegate {
  private var _responseCode as Number = 0;
  private var _data as WebRequestCallbackData;

  function initialize(
    path as String,
    storageKey as String?,
    callback as WebRequestDelegateCallback
  ) {
    WebRequestDelegate.initialize(path, storageKey, callback);
  }

  function onReceive(
    responseCode as Number,
    data as WebRequestCallbackData
  ) as Void {
    _responseCode = responseCode;
    _data = data;
    $.runWhenIdle(method(:handleAnswer));
  }

  function handleAnswer() as Void {
    var data = _data;
    _data = null;
    WebRequestDelegate.onReceive(_responseCode, data);
  }
}

class WebRequestCommand {
  var _next as WebRequestCommand?;
  var _queue as CommandExecutor?;
  var highPriority as Boolean;
  private var _path as String;
  private var _storageKey as String?;
  private var _callback as WebRequestDelegateCallback?;

  function initialize(
    path as String,
    storageKey as String,
    callback,
    highPriority as Boolean
  ) {
    _path = path;
    _storageKey = storageKey;
    _callback = callback;
    self.highPriority = highPriority;
  }

  function start() {
    var delegate = new QueuedWebRequestDelegate(
      _path,
      _storageKey,
      method(:handleResponse)
    );
    delegate.makeRequest();
  }

  function handleResponse(
    responseCode as Number,
    data as WebRequestCallbackData
  ) as Void {
    _callback.invoke(responseCode, data);
    _callback = null;

    // remove self from the queue, start the next request
    finish();
  }

  function finish() {
    var queue = _queue;
    _queue = null;

    if (queue != null) {
      queue.finishCommand();
    }
  }
}
