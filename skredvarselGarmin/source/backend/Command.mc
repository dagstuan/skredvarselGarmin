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

  function addCommand(path, storageKey, callback, isDetailed as Boolean) {
    var command = new WebRequestCommand(path, storageKey, callback, isDetailed);

    command._queue = self;

    if (_head == null) {
      _head = command;
      _tail = command;

      command.start();
    } else if (isDetailed) {
      // Let the active request finish, then fetch the selected forecasts
      // before resuming the queued forecast list refreshes.
      var previous = _head;
      while (previous._next != null && previous._next.isDetailed) {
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

class WebRequestCommand {
  var _next;
  var _queue;
  var isDetailed as Boolean;
  private var _path;
  private var _storageKey;
  private var _callback;

  function initialize(
    path as String,
    storageKey as String,
    callback,
    isDetailed as Boolean
  ) {
    _path = path;
    _storageKey = storageKey;
    _callback = callback;
    self.isDetailed = isDetailed;
  }

  function start() {
    var delegate = new WebRequestDelegate(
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
