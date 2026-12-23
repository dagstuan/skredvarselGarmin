import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.Math;

// Whether the watch keeps bitmaps in a graphics memory pool of their own.
// On other watches they take from the app's memory, so nothing extra is kept
// there.
function hasGraphicsPool() as Boolean {
  return Gfx has :createBufferedBitmap;
}

// Set when the graphics memory has run out: the app can't ask how large it is
// (3 MB on a fenix 8, 2 MB on a venu 2). The days before and after aren't kept
// then, until another day is shown (see DetailedForecastView.prepareNeighbours).
var isGraphicsPoolFull as Boolean = false;

// Lets go of everything in the graphics memory that's only there to be quick.
function releaseSpareBitmaps() as Void {
  $.isGraphicsPoolFull = true;
  $.releaseForecastListBitmaps();
  $.releaseNeighbouringDays();
  $.clearIconCache();
}

// Whether there's room for this many bitmaps of the whole screen, found by
// making them. Fonts and icons are loaded into the same memory when they're
// drawn, and drawing throws an exception if there's no room for them, so it must
// never be filled by things built ahead.
function hasSpareGraphicsMemory(numScreens as Number) as Boolean {
  var options = $.getOpaqueBitmapOptions(
    $.getDeviceScreenWidth(),
    $.getDeviceScreenHeight()
  );
  var bitmaps = [];
  try {
    for (var i = 0; i < numScreens; i++) {
      var bitmap = $.newBufferedBitmap(options);
      if (bitmap == null) {
        return false;
      }
      bitmaps.add(bitmap);
    }
  } catch (ex) {
    return false;
  }
  return true;
}

// A bitmap for a forecast page, with the options newBufferedBitmap takes, or
// null if there's no room for it even without what releaseSpareBitmaps lets go
// of. What it was for is then drawn directly every frame: slower, but not a
// crash.
function newPageBitmap(options as Dictionary) as Gfx.BufferedBitmap? {
  if (!$.hasGraphicsPool()) {
    return $.newBufferedBitmap(options);
  }
  for (var attempt = 0; attempt < 2; attempt++) {
    var bitmap = null;
    try {
      bitmap = $.newBufferedBitmap(options);
    } catch (ex instanceof Lang.Exception) {
      if ($.Debug) {
        $.log(
          Lang.format("No bitmap for $1$: $2$", [options, ex.getErrorMessage()])
        );
      }
    }
    if (bitmap != null) {
      return bitmap;
    }
    $.releaseSpareBitmaps();
  }
  return null;
}

// Options for a bitmap that's opaque all over. Without transparency, it takes
// little more than half the memory on watches with 16-bit colors.
function getOpaqueBitmapOptions(
  width as Numeric,
  height as Numeric
) as Dictionary {
  var options =
    ({
      :width => Math.ceil(width).toNumber(),
      :height => Math.ceil(height).toNumber(),
    }) as Dictionary;
  if (Gfx has :ALPHA_BLENDING_PARTIAL) {
    options[:alphaBlending] = Gfx.ALPHA_BLENDING_PARTIAL;
  }
  return options;
}

// The same, filled with black: for what's drawn on the pages' black
// background.
function newOpaquePageBitmap(
  width as Numeric,
  height as Numeric
) as Gfx.BufferedBitmap? {
  var bitmap = $.newPageBitmap($.getOpaqueBitmapOptions(width, height));
  if (bitmap != null) {
    var dc = bitmap.getDc();
    dc.setColor(Gfx.COLOR_BLACK, Gfx.COLOR_BLACK);
    dc.clear();
    if (dc has :setAntiAlias) {
      dc.setAntiAlias(true);
    }
  }
  return bitmap;
}
