import Toybox.Lang;

using Toybox.Graphics as Gfx;
using Toybox.WatchUi as Ui;

// White text in the middle of the screen, in the first of fonts, largest first,
// that it fits in.
function newCenteredText(
  dc as Gfx.Dc,
  text as String,
  fonts as Array<Gfx.FontDefinition>
) as Ui.Drawable {
  var width = dc.getWidth() * 0.8;
  var height = dc.getHeight() * 0.8;

  if (Ui has :TextArea) {
    return new Ui.TextArea({
      :text => text,
      :color => Gfx.COLOR_WHITE,
      :font => fonts,
      :locX => Ui.LAYOUT_HALIGN_CENTER,
      :locY => Ui.LAYOUT_VALIGN_CENTER,
      :justification => Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER,
      :width => width,
      :height => height,
    });
  }

  // TextArea needs API level 3.1, and one gpsmap66 variant is on 3.0.
  var font = fonts[0];
  var lines = $.getWrappedLines(dc, text, font, width);
  for (
    var i = 1;
    i < fonts.size() && lines.size() * dc.getFontHeight(font) > height;
    i++
  ) {
    font = fonts[i];
    lines = $.getWrappedLines(dc, text, font, width);
  }
  var wrapped = lines[0];
  for (var i = 1; i < lines.size(); i++) {
    wrapped += "\n" + lines[i];
  }
  return new Ui.Text({
    :text => wrapped,
    :color => Gfx.COLOR_WHITE,
    :font => font,
    :locX => dc.getWidth() / 2,
    :locY => dc.getHeight() / 2,
    :justification => Gfx.TEXT_JUSTIFY_CENTER | Gfx.TEXT_JUSTIFY_VCENTER,
  });
}

class TextAreaView extends Ui.View {
  private var _textArea as Ui.Drawable?;
  private var _text as String;

  function initialize(text as String) {
    View.initialize();

    _text = text;
  }

  function onLayout(dc as Gfx.Dc) {
    _textArea = $.newCenteredText(dc, _text, [Gfx.FONT_SMALL, Gfx.FONT_XTINY]);
  }

  function onUpdate(dc as Gfx.Dc) {
    dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_BLACK);
    dc.clear();
    _textArea.draw(dc);
  }
}
