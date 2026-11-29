import Toybox.Lang;

using Toybox.Application.Storage;

(:background)
function getHasSubscription() as Boolean {
  var storageValue = Storage.getValue($.HAS_SUBSCRIPTION_KEY) as Boolean?;

  return storageValue != null ? storageValue : false;
}

(:background)
function setHasSubscription(hasSubscription as Boolean) as Void {
  Storage.setValue($.HAS_SUBSCRIPTION_KEY, hasSubscription);
  $.writeGlanceSection();
}
