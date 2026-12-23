import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.WatchUi as Ui;

// The avalanche problem icons (valid expositions and exposed height), kept
// across problem pages and days: drawing them took about 40 ms per problem
// page on a fenix 8, and the same problem often shows on several days. Only
// on watches with a separate graphics memory pool, since the bitmaps would
// take too much of the app's memory on older watches.
const ICON_CACHE_SIZE = 8;
var iconCache as Dictionary<String, Gfx.BufferedBitmap> = {};
var iconCacheKeys as Array<String> = [];

function getCachedIcon(key as String) as Gfx.BufferedBitmap? {
  return $.iconCache[key];
}

function cacheIcon(key as String, icon as Gfx.BufferedBitmap) as Void {
  if (!(Gfx has :createBufferedBitmap)) {
    return;
  }
  if ($.iconCacheKeys.size() >= ICON_CACHE_SIZE) {
    $.iconCache.remove($.iconCacheKeys[0]);
    $.iconCacheKeys = $.iconCacheKeys.slice(1, null);
  }
  $.iconCache[key] = icon;
  $.iconCacheKeys.add(key);
}

// Lets go of the icons when the graphics memory is full (see newPageBitmap).
function clearIconCache() as Void {
  $.iconCache = {};
  $.iconCacheKeys = [];
}

// The font for the "N" over the valid expositions, loaded once.
var expositionsFont as Ui.FontResource?;

function getExpositionsFont() as Ui.FontResource {
  if ($.expositionsFont == null) {
    $.expositionsFont = Ui.loadResource($.Rez.Fonts.roboto) as Ui.FontResource;
  }
  return $.expositionsFont;
}
