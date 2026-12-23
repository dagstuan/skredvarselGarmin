import Toybox.Lang;
import Toybox.System;

using Toybox.Application.Properties;

(:background)
var enableBackgroundFetching as Lang.Boolean?;

(:background)
function getEnableBackgroundFetching() as Lang.Boolean {
  if ($.enableBackgroundFetching == null) {
    var enabled =
      Properties.getValue("enableBackgroundFetching") as Lang.Boolean?;
    $.enableBackgroundFetching = enabled != null ? enabled : true;
  }

  return $.enableBackgroundFetching;
}

// Whether the background process can write to Storage. Before Connect IQ 3.2.0
// (gpsmap66 and vivoactive3mlte) that throws an exception, so those watches
// only fetch forecasts in the app.
(:glance,:background)
function canStoreInBackground() as Lang.Boolean {
  var version = System.getDeviceSettings().monkeyVersion;
  return version[0] > 3 || (version[0] == 3 && version[1] >= 2);
}
