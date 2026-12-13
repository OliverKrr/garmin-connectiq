import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The whole coach note of a day, scrolled with UP/DOWN or swipes: headline, body and the range.
// START on the Today or Tomorrow page opens it; BACK returns.
class NoteReader extends WatchUi.View {
    private var _label as String;
    private var _note as Dictionary;
    private var _lines as Array<Array>?;  // [text, font, color] per wrapped line
    private var _top as Number = 0;
    private var _visible as Number = 1;

    function initialize(label as String, note as Dictionary) {
        View.initialize();
        _label = label;
        _note = note;
    }

    function onLayout(dc as Graphics.Dc) as Void {
        var w = dc.getWidth() * 72 / 100;
        var lines = [] as Array<Array>;
        add(lines, Note.str(_note["h"]), Graphics.FONT_TINY, Style.TEXT, w);
        add(lines, Note.str(_note["b"]), Graphics.FONT_XTINY, Style.SOFT, w);
        var keys = ["f", "p", "c"];
        var names = ["Floor: ", "Plan: ", "Ceiling: "];
        var colors = [Pages.FLOOR, Style.GREEN, Style.AMBER];
        for (var i = 0; i < 3; i++) {
            var v = Note.str(_note[keys[i]]);
            if (v.length() > 0) {
                add(lines, names[i] + v, Graphics.FONT_XTINY, colors[i], w);
            }
        }
        _lines = lines;
        _visible = (dc.getHeight() * 66 / 100) / dc.getFontHeight(Graphics.FONT_XTINY);
    }

    // Wraps text to the width and appends its lines, plus a small gap.
    private function add(lines as Array<Array>, s as String, font as Graphics.FontType, color as Number, w as Number) as Void {
        if (s.length() == 0) {
            return;
        }
        var wrapped = Graphics.fitTextToArea(s, font, w, 4000, false);
        var rest = wrapped == null ? s : wrapped;
        var parts = Note.splitLines(rest);
        for (var i = 0; i < parts.size(); i++) {
            lines.add([parts[i], font, color]);
        }
        lines.add(["", Graphics.FONT_XTINY, color]);
    }

    function scroll(by as Number) as Void {
        var n = (_lines as Array).size();
        var max = n - _visible;
        _top += by;
        if (_top > max) { _top = max; }
        if (_top < 0) { _top = 0; }
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Style.TEXT, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 11 / 100, Graphics.FONT_XTINY, _label, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var lines = _lines as Array<Array>;
        var y = h * 18 / 100;
        var bottom = h * 86 / 100;
        for (var i = _top; i < lines.size(); i++) {
            var font = lines[i][1] as Graphics.FontType;
            var lh = dc.getFontHeight(font);
            if (y + lh > bottom) {
                break;
            }
            dc.setColor(lines[i][2] as Number, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, y, font, lines[i][0] as String, Graphics.TEXT_JUSTIFY_CENTER);
            y += (lines[i][0] as String).length() == 0 ? lh / 3 : lh;
        }
        // Scroll hints.
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        if (_top > 0) {
            dc.fillPolygon([[w / 2 - 10, h * 17 / 100], [w / 2 + 10, h * 17 / 100], [w / 2, h * 15 / 100]]);
        }
        if (_top < lines.size() - _visible) {
            dc.fillPolygon([[w / 2 - 10, h * 89 / 100], [w / 2 + 10, h * 89 / 100], [w / 2, h * 91 / 100]]);
        }
    }
}

class NoteReaderDelegate extends WatchUi.BehaviorDelegate {
    private var _view as NoteReader;

    function initialize(view as NoteReader) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.scroll(3);
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.scroll(-3);
        return true;
    }

    function onSelect() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
