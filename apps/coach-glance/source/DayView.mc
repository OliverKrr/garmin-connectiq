import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// One day of the week: the coach's status, headline, the planned workout, floor / plan / ceiling
// and the note's text. Each line is wrapped to the width the round screen has at its height, and
// the text is cut into screens rather than scrolled line by line: one swipe, button press or tap
// turns a whole screen, and past the last screen comes the next day.
class DayView extends WatchUi.View {
    private var _week as CoachView;
    private var _offset as Number;
    private var _page as Number = 0;
    private var _toLast as Boolean = false;
    // [page, y, text, font, color, prefix or null, prefix colour, isPill] per line; null = rebuild.
    private var _lines as Array<Array>?;
    private var _pages as Number = 1;

    function initialize(week as CoachView, offset as Number) {
        View.initialize();
        _week = week;
        _offset = offset;
    }

    // Next screen, else the next day. False when there is nothing after.
    function next() as Boolean {
        if (_page < _pages - 1) {
            _page++;
        } else if (_offset < Feed.WEEK - 1) {
            show(_offset + 1, false);
        } else {
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    // The next day's first screen, skipping the rest of this one.
    function nextDay() as Boolean {
        if (_offset >= Feed.WEEK - 1) {
            return false;
        }
        show(_offset + 1, false);
        WatchUi.requestUpdate();
        return true;
    }

    function previous() as Boolean {
        if (_page > 0) {
            _page--;
        } else if (_offset > 0) {
            show(_offset - 1, true);
        } else {
            return false;
        }
        WatchUi.requestUpdate();
        return true;
    }

    private function show(offset as Number, atEnd as Boolean) as Void {
        _offset = offset;
        _week.day = offset;
        _lines = null;
        _page = 0;
        _toLast = atEnd;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Style.TEXT, Graphics.COLOR_BLACK);
        dc.clear();
        if (_lines == null) {
            build(dc);
            if (_toLast) {
                _page = _pages - 1;
                _toLast = false;
            }
        }
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 9 / 100, Graphics.FONT_XTINY, label(dc), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var lines = _lines as Array<Array>;
        for (var i = 0; i < lines.size(); i++) {
            var l = lines[i];
            if (l[0] != _page) {
                continue;
            }
            draw(dc, l);
        }
        // Screen dots at the bottom.
        if (_pages > 1) {
            var r = w / 120 + 1;
            var x0 = w / 2 - (_pages - 1) * 2 * r;
            for (var i = 0; i < _pages; i++) {
                dc.setColor(i == _page ? Style.TEXT : Style.DIM, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(x0 + i * 4 * r, h * 95 / 100, r);
            }
        }
    }

    private function draw(dc as Graphics.Dc, l as Array) as Void {
        var w = dc.getWidth();
        var y = l[1] as Number;
        var text = l[2] as String;
        var font = l[3] as Graphics.FontType;
        if (l[7] == true) {
            Pages.pill(dc, w / 2, y + dc.getFontHeight(font) / 2, text, l[4] as Number);
            return;
        }
        var prefix = l[5] as String?;
        if (prefix == null) {
            dc.setColor(l[4] as Number, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, y, font, text, Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }
        var pw = dc.getTextWidthInPixels(prefix, font);
        var x = (w - pw - dc.getTextWidthInPixels(text, font)) / 2;
        dc.setColor(l[6] as Number, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, prefix, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(l[4] as Number, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + pw, y, font, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // "TODAY · MON 15", "TOMORROW · TUE 16", "THU 18".
    // "TODAY · MON 28", or only "TODAY" where the round screen has no room for both.
    private function label(dc as Graphics.Dc) as String {
        var m = Time.today().add(new Time.Duration(_offset * 86400));
        var g = Gregorian.info(m, Time.FORMAT_MEDIUM);
        var date = (g.day_of_week as String).toUpper() + " " + g.day;
        if (_offset > 1) {
            return date;
        }
        var name = _offset == 0 ? "TODAY" : "TOMORROW";
        var full = name + " · " + date;
        var h = dc.getHeight();
        var glyphs = dc.getFontHeight(Graphics.FONT_XTINY) * 6 / 10;
        var room = Round.width(dc.getWidth(), h, h * 9 / 100 - glyphs / 2, glyphs);
        return dc.getTextWidthInPixels(full, Graphics.FONT_XTINY) <= room ? full : name;
    }

    // The day as blocks: [text, font, color, prefix, prefix colour, isPill].
    private function blocks() as Array<Array> {
        var out = [] as Array<Array>;
        var f = Feed.load();
        var d = f == null ? [null, [], ["", 0]] : Feed.dayOf(f, _offset);
        var n = d[0] as Dictionary?;
        var wo = Pages.workoutLine(d[1], "");
        if (n != null && n["s"] != null) {
            out.add([Style.statusLabel(n["s"]), Graphics.FONT_XTINY, Style.statusColor(n["s"]), null, 0, true]);
        }
        var head = n == null ? "" : Note.str(n["h"]);
        if (head.length() == 0) {
            head = wo.length() > 0 ? wo : "Rest day";
            wo = "";
        }
        out.add([head, Graphics.FONT_TINY, Style.TEXT, null, 0, false]);
        if (n == null) {
            out.add([wo.length() > 0 ? "Planned: " + wo : "", Graphics.FONT_XTINY, Style.SOFT, null, 0, false]);
            out.add(["No coach note for this day yet.", Graphics.FONT_XTINY, Style.GREY, null, 0, false]);
            return out;
        }
        var keys = ["f", "p", "c"];
        var names = ["Floor ", "Plan ", "Ceiling "];
        var colors = [Pages.FLOOR, Style.GREEN, Style.AMBER];
        var any = false;
        for (var i = 0; i < 3; i++) {
            var v = Note.str(n[keys[i]]);
            if (v.length() > 0) {
                out.add([v, Graphics.FONT_XTINY, i == 1 ? Style.TEXT : Style.SOFT, names[i], colors[i], false]);
                any = true;
            }
        }
        // Alternatives to the plan: another sport or another kind of session.
        var opts = n["o"];
        if (opts instanceof Array) {
            for (var i = 0; i < opts.size(); i++) {
                out.add([opts[i] as String, Graphics.FONT_XTINY, Style.SOFT, "or ", Style.GREY, false]);
            }
        }
        // The calendar's workout, unless the plan line already names it.
        if (wo.length() > 0 && !any) {
            out.add(["Planned: " + wo, Graphics.FONT_XTINY, Style.SOFT, null, 0, false]);
        }
        out.add([Note.str(n["b"]), Graphics.FONT_XTINY, Style.SOFT, null, 0, false]);
        return out;
    }

    // Lays the blocks out into screens.
    private function build(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var top = h * 15 / 100;
        var bottom = h * 91 / 100;
        var pad = w * 4 / 100;
        var lines = [] as Array<Array>;
        var page = 0;
        var y = top;
        var bs = blocks();
        for (var b = 0; b < bs.size(); b++) {
            var blk = bs[b];
            var text = blk[0] as String;
            if (text.length() == 0) {
                continue;
            }
            var font = blk[1] as Graphics.FontType;
            var lh = dc.getFontHeight(font);
            if (blk[5] == true) {
                if (y + lh > bottom) { page++; y = top; }
                lines.add([page, y, text, font, blk[2], null, 0, true]);
                y += lh + lh / 4;
                continue;
            }
            // A text block starts on a fresh screen rather than with one line at the bottom.
            if (y + 2 * lh > bottom && y > top) { page++; y = top; }
            var prefix = blk[3] as String?;
            var words = split(text);
            var space = dc.getTextWidthInPixels(" ", font);
            var i = 0;
            var first = true;
            while (i < words.size()) {
                if (y + lh > bottom) { page++; y = top; }
                var avail = Round.width(w, h, y, lh) - 2 * pad;
                var line = "";
                var used = first && prefix != null ? dc.getTextWidthInPixels(prefix, font) : 0;
                while (i < words.size()) {
                    var word = words[i] as String;
                    var ww = dc.getTextWidthInPixels(word, font);
                    var add = line.length() == 0 ? ww : space + ww;
                    if (line.length() > 0 && used + add > avail) {
                        break;
                    }
                    line = line.length() == 0 ? word : line + " " + word;
                    used += add;
                    i++;
                }
                lines.add([page, y, line, font, blk[2], first ? prefix : null, blk[4], false]);
                first = false;
                y += lh;
            }
            y += lh / 3;
        }
        _lines = lines;
        _pages = page + 1;
    }

    private function split(s as String) as Array<String> {
        var out = [] as Array<String>;
        var rest = s;
        while (rest.length() > 0) {
            var sp = rest.find(" ");
            if (sp == null) {
                out.add(rest);
                break;
            }
            if (sp > 0) {
                out.add(rest.substring(0, sp) as String);
            }
            rest = rest.substring(sp + 1, rest.length()) as String;
        }
        return out;
    }
}

// The width of a round screen across a line of text: the chord at whichever of the line's top
// and bottom edges lies farther from the centre.
module Round {
    function width(w as Number, h as Number, y as Number, lh as Number) as Number {
        var r = h / 2;
        var a = (y - r).abs();
        var b = (y + lh - r).abs();
        var e = a > b ? a : b;
        if (e >= r) {
            return 0;
        }
        return (2 * Math.sqrt(r * r - e * e)).toNumber() * w / h;
    }
}

// UP/DOWN, swipes up/down, START and taps turn screens (and days); a swipe left jumps to the next
// day; BACK or a swipe right returns to the week.
class DayDelegate extends WatchUi.BehaviorDelegate {
    private var _view as DayView;

    function initialize(view as DayView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.next();
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.previous();
        return true;
    }

    function onSelect() as Boolean {
        _view.next();
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        if (evt.getDirection() == WatchUi.SWIPE_LEFT) {
            _view.nextDay();
            return true;
        }
        return false;
    }

    // A tap turns the screen too, but never closes the day: closing is BACK or a swipe right.
    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        _view.next();
        return true;
    }
}
