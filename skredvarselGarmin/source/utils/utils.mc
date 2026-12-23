import Toybox.Lang;

using Toybox.WatchUi as Ui;
using Toybox.Application;
using Toybox.Graphics;
using Toybox.Time;
using Toybox.Time.Gregorian;
using Toybox.System;
using Toybox.Math;

(:debug)
const Debug = true;
(:release)
const Debug = false;

// AvalancheProblemType IDs matching the backend enum
const PROBLEM_TYPE_NOT_GIVEN = 0;
const PROBLEM_TYPE_NEW_SNOW_LOOSE = 3;
const PROBLEM_TYPE_WET_SNOW_LOOSE = 5;
const PROBLEM_TYPE_NEW_SNOW_SLAB = 7;
const PROBLEM_TYPE_WIND_DRIFTED_SNOW = 10;
const PROBLEM_TYPE_PERSISTENT_WEAK_LAYER = 30;
const PROBLEM_TYPE_WET_SNOW_SLAB = 45;
const PROBLEM_TYPE_GLIDING_SNOW = 50;

function getProblemTypeName(typeId as Number) as String {
  if (typeId == PROBLEM_TYPE_NEW_SNOW_LOOSE) {
    return $.getOrLoadResourceString(
      "Nysnø (løssnøskred)",
      :ProblemTypeNewSnowLoose
    );
  } else if (typeId == PROBLEM_TYPE_WET_SNOW_LOOSE) {
    return $.getOrLoadResourceString(
      "Våt snø (løssnøskred)",
      :ProblemTypeWetSnowLoose
    );
  } else if (typeId == PROBLEM_TYPE_NEW_SNOW_SLAB) {
    return $.getOrLoadResourceString(
      "Nysnø (flakskred)",
      :ProblemTypeNewSnowSlab
    );
  } else if (typeId == PROBLEM_TYPE_WIND_DRIFTED_SNOW) {
    return $.getOrLoadResourceString(
      "Fokksnø (flakskred)",
      :ProblemTypeWindDriftedSnow
    );
  } else if (typeId == PROBLEM_TYPE_PERSISTENT_WEAK_LAYER) {
    return $.getOrLoadResourceString(
      "Vedvarende svakt lag (flakskred)",
      :ProblemTypePersistentWeakLayer
    );
  } else if (typeId == PROBLEM_TYPE_WET_SNOW_SLAB) {
    return $.getOrLoadResourceString(
      "Våt snø (flakskred)",
      :ProblemTypeWetSnowSlab
    );
  } else if (typeId == PROBLEM_TYPE_GLIDING_SNOW) {
    return $.getOrLoadResourceString("Glideskred", :ProblemTypeGlidingSnow);
  }

  return $.getOrLoadResourceString("Ikke gitt", :NotGiven);
}

const DrawOutlines = false;

(:glance)
const TIME_TO_SHOW_LOADING = Gregorian.SECONDS_PER_DAY;

const TIME_TO_CONSIDER_DATA_STALE = Gregorian.SECONDS_PER_HOUR / 2;

// Region id -> [name, short name], so the forecast list and the detailed
// forecast don't load the region names resource for every region drawn.
var regionNamesCache as Dictionary<String, [String, String]> = {};

function getCachedRegionNames(regionId as String) as [String, String] {
  var names = $.regionNamesCache[regionId];
  if (names == null) {
    names = $.getRegionNames(regionId);
    $.regionNamesCache[regionId] = names;
  }
  return names;
}

// Whether two simple forecasts (or location forecasts) show the same: the
// same region, and the same days with the same danger levels and
// emergencies. False if a is null.
function isSameSimpleForecast(
  a as SimpleForecastData?,
  b as SimpleForecastData
) as Boolean {
  if (a == null) {
    return false;
  }

  var warningsA = a;
  var warningsB = b;
  if (a instanceof Lang.Dictionary) {
    if (
      !(b instanceof Lang.Dictionary) ||
      !$.equalsNullable(a["regionId"], (b as Dictionary)["regionId"])
    ) {
      return false;
    }
    warningsA = a["warnings"];
    warningsB = (b as Dictionary)["warnings"];
  }

  var arrayA = warningsA as Array;
  var arrayB = warningsB as Array;
  if (arrayA.size() != arrayB.size()) {
    return false;
  }
  for (var i = 0; i < arrayA.size(); i++) {
    var warningA = arrayA[i] as SimpleAvalancheWarning;
    var warningB = arrayB[i] as SimpleAvalancheWarning;
    var validityA = warningA["validity"] as Array;
    var validityB = warningB["validity"] as Array;
    if (
      warningA["dangerLevel"] != warningB["dangerLevel"] ||
      warningA["hasEmergency"] != warningB["hasEmergency"] ||
      !$.equalsNullable(validityA[0], validityB[0]) ||
      !$.equalsNullable(validityA[1], validityB[1])
    ) {
      return false;
    }
  }
  return true;
}

// Whether a and b are equal, also when either is null.
function equalsNullable(a as Object?, b as Object?) as Boolean {
  return a == null ? b == null : a.equals(b);
}

// When "Oppdater varsler" in the forecast list was last selected, in seconds
// since the epoch. Detailed forecasts fetched before it count as stale.
var refreshRequestedAt as Number?;

// Storage keys of the simple forecasts fetched since the app started.
var fetchedSinceLaunch as Dictionary<String, Boolean> = {};

// Whether to fetch the simple forecast stored under storageKey, given the
// stored data's age (null if there is none). The forecast list and the widget
// fetch each forecast the first time it's shown after launch, even if the
// stored data is young, and later when it's stale. Returning true marks it as
// fetched. Detailed forecasts are only fetched when stale, see
// DetailedForecastViewPageLoopDelegate.
function shouldFetchForecast(storageKey as String, dataAge as Number?) as Boolean {
  if (
    dataAge == null ||
    dataAge > TIME_TO_CONSIDER_DATA_STALE ||
    !$.fetchedSinceLaunch.hasKey(storageKey)
  ) {
    $.fetchedSinceLaunch[storageKey] = true;
    return true;
  }

  return false;
}

(:background)
const NEXT_DAY_FORECAST_HOUR = 17;

function getSortedNorwegianRegionIds() as Array<String> {
  return [
    "3003",
    "3006",
    "3007",
    "3009",
    "3010",
    "3011",
    "3012",
    "3013",
    "3014",
    "3015",
    "3016",
    "3017",
    "3018",
    "3022",
    "3023",
    "3024",
    "3027",
    "3028",
    "3029",
    "3031",
    "3032",
    "3034",
    "3035",
    "3037",
  ];
}

(:background)
function isSwedishRegion(regionId as String) as Boolean {
  return regionId.substring(0, 3).equals("se_");
}

(:background)
function getSwedishNumericRegionId(regionId as String) as String {
  return regionId.substring(3, regionId.length());
}

(:glance)
function getRegionName(regionId as String or Number) as String {
  return $.getRegionNames(regionId)[0];
}

(:glance)
function getShortRegionName(regionId as String or Number) as String {
  return $.getRegionNames(regionId)[1];
}

// [name, short name] of a region. The names are stored in one string resource
// per country instead of in code, since the glance has little memory and only
// shows one region. Only that country's names are loaded, while looking up.
(:glance)
function getRegionNames(regionId as String or Number) as [String, String] {
  var id = regionId.toString();
  var isSwedish = $.isSwedishRegion(id);
  var key = ";" + (isSwedish ? $.getSwedishNumericRegionId(id) : id) + "=";

  var names =
    $.loadResource(
      isSwedish
        ? Rez.Strings.SwedishRegionNames
        : Rez.Strings.NorwegianRegionNames
    ) as String;
  var start = names.find(key);
  if (start == null) {
    var unknownName = isSwedish ? id : "Ukjent region";
    return [unknownName, unknownName];
  }

  names = names.substring(start + key.length(), names.length());
  names = names.substring(0, names.find(";"));
  var separator = names.find("|");
  return [
    names.substring(0, separator),
    names.substring(separator + 1, names.length()),
  ];
}

// Loads something from Rez. All of them go through here since the editor's
// analysis takes the ids in Rez for symbols. Ui.loadResource and not
// Application.loadResource, which needs API level 3.1: one gpsmap66 variant is
// on 3.0.
(:glance)
function loadResource(id as ResourceId or Symbol) as Ui.Resource {
  return Ui.loadResource(id as ResourceId);
}

(:background)
function canMakeWebRequest() as Boolean {
  var deviceSettings = System.getDeviceSettings();
  var connectionInfo = deviceSettings.connectionInfo;

  return connectionInfo[:bluetooth][:state].equals(
    System.CONNECTION_STATE_CONNECTED
  );
}

// Cached, since System.getDeviceSettings is slow (~5 ms on a fenix 8) and
// the glance can draw often.
(:glance)
var deviceScreenWidth as Number?;

(:glance)
function getDeviceScreenWidth() as Number {
  if ($.deviceScreenWidth == null) {
    $.deviceScreenWidth = System.getDeviceSettings().screenWidth;
  }
  return $.deviceScreenWidth;
}

// Cached like deviceScreenWidth: each detailed forecast view needs it.
var deviceScreenHeight as Number?;

function getDeviceScreenHeight() as Number {
  if ($.deviceScreenHeight == null) {
    $.deviceScreenHeight = System.getDeviceSettings().screenHeight;
  }
  return $.deviceScreenHeight;
}

(:glance)
function colorize(dangerLevel as Number) as Graphics.ColorType {
  if (dangerLevel == 1) {
    return 0x00ff00;
  } else if (dangerLevel == 2) {
    return 0xffff55;
  } else if (dangerLevel == 3) {
    return 0xffaa00;
  } else if (dangerLevel == 4) {
    return 0xff0000;
  } else if (dangerLevel == 5) {
    return 0x550000;
  }

  return 0xaaaaaa;
}

(:background)
function arrayContainsString(arr as Array<String>, str as String) {
  for (var i = 0; i < arr.size(); i++) {
    if (arr[i].equals(str)) {
      return true;
    }
  }

  return false;
}

(:background)
function removeStringFromArray(
  currArray as Array<String>,
  value as String
) as Array<String> {
  var newArray = [] as Array<String>;
  for (var i = 0; i < currArray.size(); i++) {
    var elem = currArray[i];
    if (!elem.equals(value)) {
      newArray.add(elem);
    }
  }

  return newArray;
}

public function minValue(arr as Array<Number>) {
  var size = arr.size();
  if (size == 0) {
    throw new SkredvarselGarminException("Empty array sent to minValue");
  }

  var min = 2147483647;
  for (var i = 0; i < size; i++) {
    var val = arr[i];
    if (val < min) {
      min = val;
    }
  }
  return min;
}

function lowercaseFirstChar(str as String) as String {
  if (str.length() == 0) {
    return str;
  }

  var firstChar = str.substring(0, 1).toLower();
  var rest = str.substring(1, str.length());

  return firstChar + rest;
}

(:release)
public function log(message as String) {}

(:debug,:background)
public function log(message as String) {
  var info = Gregorian.utcInfo(Time.now(), Time.FORMAT_MEDIUM);

  System.println(
    Lang.format("$1$:$2$:$3$ $4$ $5$ $6$ $7$ - $8$", [
      info.hour.format("%02u"),
      info.min.format("%02u"),
      info.sec.format("%02u"),
      info.day_of_week,
      info.day,
      info.month,
      info.year,
      message,
    ])
  );
}

var halfWidthDangerLevelIcon = null;
function getHalfWidthDangerLevelIcon() {
  if ($.halfWidthDangerLevelIcon == null) {
    var level2 = $.loadResource($.Rez.Drawables.Level2) as Ui.BitmapResource;
    $.halfWidthDangerLevelIcon = level2.getWidth() / 2;
  }
  return $.halfWidthDangerLevelIcon;
}

function getIconResourceForDangerLevel(dangerLevel as Number) {
  if (dangerLevel == 1) {
    return $.Rez.Drawables.Level1;
  } else if (dangerLevel == 2) {
    return $.Rez.Drawables.Level2;
  } else if (dangerLevel == 3) {
    return $.Rez.Drawables.Level3;
  } else if (dangerLevel == 4 || dangerLevel == 5) {
    return $.Rez.Drawables.Level4_5;
  }

  return $.Rez.Drawables.NoLevel;
}

(:release)
function drawOutline(
  dc as Graphics.Dc,
  x0 as Numeric,
  y0 as Numeric,
  width as Numeric,
  height as Numeric
) {}

(:debug,:glance)
function drawOutline(
  dc as Graphics.Dc,
  x0 as Numeric,
  y0 as Numeric,
  width as Numeric,
  height as Numeric
) {
  dc.setPenWidth(1);
  dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);

  dc.drawRectangle(x0, y0, width, height);
}

// Converts [aboveTreeline, atTreeline, belowTreeline] booleans to an exposedHeightFill value.
// Uses the 3-piece triplet icon; each zone maps to top/mid/bottom triplet independently.
// 3=above+below, 4=treeline only, 5=above only, 6=below only,
// 7=above+treeline, 8=treeline+below, 9=all three
function exposedHeightZonesToFill(zones as Array<Boolean>) as Number {
  var above = zones[0];
  var atLine = zones[1];
  var below = zones[2];

  if (above && !atLine && !below) {
    return 5;
  }
  if (!above && !atLine && below) {
    return 6;
  }
  if (!above && atLine && !below) {
    return 4;
  }
  if (above && atLine && !below) {
    return 7;
  }
  if (!above && atLine && below) {
    return 8;
  }
  if (above && !atLine && below) {
    return 3;
  }
  if (above && atLine && below) {
    return 9;
  }
  return 0;
}

function clamp(value as Numeric, low as Numeric, high as Numeric) as Numeric {
  if (value < low) {
    return low;
  } else if (value > high) {
    return high;
  }
  return value;
}

function min(a as Numeric, b as Numeric) {
  return a < b ? a : b;
}

function max(arr as Array<Numeric>) {
  var max = arr[0];
  for (var i = 0; i < arr.size(); i++) {
    if (arr[i] > max) {
      max = arr[i];
    }
  }

  return max;
}

(:background)
public function getDangerLevelToday(
  forecast as SimpleAvalancheForecast
) as Number {
  var today = $.getToday();
  for (var i = 0; i < forecast.size(); i++) {
    var warning = forecast[i];
    var validity = warning["validity"] as Array;
    if (
      today.compare($.parseDate(validity[0])) >= 0 &&
      today.compare($.parseDate(validity[1])) < 0
    ) {
      return warning["dangerLevel"];
    }
  }

  return 0;
}

public function getDisplayDateForWarning(
  warning as DetailedAvalancheWarning
) as Time.Moment {
  return $.parseDate((warning["validity"] as Array)[1]).subtract(
    new Time.Duration(1)
  );
}

public function getStartDateForDetailedWarnings() {
  var startDate = $.getToday();
  var now = Gregorian.info($.getNow(), Time.FORMAT_SHORT);
  if (now.hour >= $.NEXT_DAY_FORECAST_HOUR) {
    startDate = addDays(startDate, 1);
  }
  return startDate;
}

public function getDateIndexForDetailedWarnings(
  warnings as Array<DetailedAvalancheWarning>,
  date as Time.Moment
) {
  for (var i = 0; i < warnings.size(); i++) {
    var validity = warnings[i]["validity"] as Array;
    if (
      date.compare($.parseDate(validity[0])) >= 0 &&
      date.compare($.parseDate(validity[1])) < 0
    ) {
      return i;
    }
  }

  return -1;
}

// With the options Graphics.createBufferedBitmap takes. Throws an exception if
// there's no memory for it.
(:glance)
public function newBufferedBitmap(
  options as Dictionary
) as Graphics.BufferedBitmap {
  if (!(Graphics has :createBufferedBitmap)) {
    return new Graphics.BufferedBitmap(options);
  }
  // get() is documented to return null if it fails.
  var bitmap = Graphics.createBufferedBitmap(options).get();
  if (bitmap == null) {
    throw new Lang.OperationNotAllowedException("No memory for the bitmap");
  }
  return bitmap as Graphics.BufferedBitmap;
}

(:glance)
public function getStorageDataAge(data as Array) {
  return Time.now().compare(new Time.Moment(data[1]));
}
