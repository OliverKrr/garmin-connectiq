import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Drawing of the app's pages. Positions are fractions of the screen so one layout serves the
// 416-466 px AMOLED and the 260-280 px MIP rounds.
module Pages {
    const FLOOR = 0x6FA8DC;

    // Returns true when headline or text did not fit whole (the reader shows it all).
    function note(dc as Graphics.Dc, f as Dictionary, label as String, n as Dictionary?, wo) as Boolean {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 13 / 100, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var s = n == null ? null : n["s"];
        pill(dc, w / 2, h * 21 / 100, Style.statusLabel(s), Style.statusColor(s));

        var head = n == null ? "" : Note.str(n["h"]);
        var body = n == null ? "" : Note.str(n["b"]);
        if (head.length() == 0) {
            head = workoutLine(wo, "Rest day");
        }
        if (n == null) {
            body = "No coach note for this day yet.";
        }
        var cut = text(dc, head, Style.TEXT, [Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY],
            w * 10 / 100, h * 26 / 100, w * 80 / 100, h * 19 / 100);
        cut = text(dc, body, Style.SOFT, [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY],
            w * 12 / 100, h * 46 / 100, w * 76 / 100, h * 41 / 100) || cut;
        return cut;
    }

    function range(dc as Graphics.Dc, n as Dictionary?, wo) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 13 / 100, Graphics.FONT_XTINY, "WORKOUT RANGE", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var floor = n == null ? "" : Note.str(n["f"]);
        var plan = n == null ? "" : Note.str(n["p"]);
        var ceil = n == null ? "" : Note.str(n["c"]);
        var planned = workoutLine(wo, "");
        if (plan.length() == 0) {
            plan = planned.length() > 0 ? planned : "Rest day";
        } else if (planned.length() > 0) {
            dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 19 / 100, Graphics.FONT_XTINY, CoachGlance.fit(dc, planned, w * 60 / 100),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        var labels = ["FLOOR", "PLAN", "CEILING"];
        var texts = [floor, plan, ceil];
        var colors = [FLOOR, Style.GREEN, Style.AMBER];
        var dose = [40, 70, 100];
        var rowH = h * 20 / 100;
        // One font for all three rows, the largest that fits the longest of them.
        var font = bestFont(texts, [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY], w * 54 / 100, rowH);
        for (var i = 0; i < 3; i++) {
            var y = h * 25 / 100 + i * (rowH + h / 100);
            var lx = w * 13 / 100;
            var empty = (texts[i] as String).length() == 0;
            dc.setColor(empty ? Style.DIM : colors[i], Graphics.COLOR_TRANSPARENT);
            dc.drawText(lx, y + rowH * 30 / 100, Graphics.FONT_XTINY, labels[i], Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            var barW = (w * 18 / 100) * (dose[i] as Number) / 100;
            dc.setColor(Style.DIM, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(lx, y + rowH * 58 / 100, w * 18 / 100, h / 60 + 2, 2);
            if (!empty) {
                dc.setColor(colors[i], Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(lx, y + rowH * 58 / 100, barW, h / 60 + 2, 2);
            }
            text(dc, empty ? "—" : texts[i] as String, i == 1 ? Style.TEXT : Style.SOFT,
                [font], w * 34 / 100, y, w * 54 / 100, rowH);
        }
    }

    function load(dc as Graphics.Dc, f as Dictionary) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        var ramp = f["ramp"];
        var title = ramp instanceof Float ? "LOAD · RAMP " + (ramp >= 0 ? "+" : "") + ramp.format("%.1f") : "LOAD · 6 WEEKS";
        dc.drawText(w / 2, h * 13 / 100, Graphics.FONT_XTINY, title, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var ctl = f["ctl"] as Array;
        var atl = f["atl"] as Array;
        var cx = w * 14 / 100;
        var cw = w * 72 / 100;
        Style.lines(dc, cx, h * 20 / 100, cw, h * 33 / 100, [ctl, atl], [Style.FITNESS, Style.FATIGUE], [3, 2], 0);

        // Form bars around a zero line, capped at +-30.
        var zero = h * 63 / 100;
        var half = h * 6 / 100;
        dc.setColor(Style.DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(cx, zero, cx + cw, zero);
        var n = ctl.size();
        var bw = cw / n;
        for (var i = 0; i < n; i++) {
            var c = ctl[i] as Number;
            var a = atl[i] as Number;
            if (c < 0 || a < 0) {
                continue;
            }
            var form = c - a;
            var len = (form > 30 ? 30 : (form < -30 ? -30 : form)) * half / 30;
            dc.setColor(Style.formColor(form), Graphics.COLOR_TRANSPARENT);
            var x = cx + i * cw / n;
            if (len >= 0) {
                dc.fillRectangle(x, zero - len, bw > 2 ? bw - 1 : bw, len + 1);
            } else {
                dc.fillRectangle(x, zero, bw > 2 ? bw - 1 : bw, -len + 1);
            }
        }

        var fit = Feed.last(ctl);
        var fat = Feed.last(atl);
        var form = Feed.form(f);
        stat(dc, w * 24 / 100, h * 71 / 100, fit == null ? "--" : fit.toString(), "fitness", Style.FITNESS);
        stat(dc, w * 50 / 100, h * 71 / 100, fat == null ? "--" : fat.toString(), "fatigue", Style.FATIGUE);
        stat(dc, w * 76 / 100, h * 71 / 100, form == null ? "--" : Style.signed(form), "form", Style.formColor(form));

        // HRV as 7-day mean against the 28-day mean, the way the coach reads it.
        var parts = [] as Array<String>;
        var hrv7 = Feed.mean(f["hrv"], 7);
        var hrv28 = Feed.mean(f["hrv"], 28);
        if (hrv7 != null && hrv28 != null) {
            parts.add("HRV " + hrv7 + " (" + hrv28 + ")");
        }
        var rhr = Feed.last(f["rhr"]);
        if (rhr != null) {
            parts.add("RHR " + rhr);
        }
        var line = "";
        for (var i = 0; i < parts.size(); i++) {
            line = i == 0 ? parts[i] : line + " · " + parts[i];
        }
        dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 86 / 100, Graphics.FONT_XTINY, line, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function stat(dc as Graphics.Dc, x as Number, y as Number, value as String, label as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_SMALL, value, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + dc.getFontHeight(Graphics.FONT_SMALL) * 70 / 100, Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // A filled pill with dark text, e.g. the status of the note.
    function pill(dc as Graphics.Dc, x as Number, y as Number, label as String, color as Number) as Void {
        var font = Graphics.FONT_XTINY;
        var tw = dc.getTextWidthInPixels(label, font);
        var th = dc.getFontHeight(font);
        var pw = tw + th;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - pw / 2, y - th / 2, pw, th, th / 2);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, label, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Wrapped, centred text in a box: the first font of the list that fits without cutting, else
    // the last one, cut with an ellipsis.
    function text(dc as Graphics.Dc, s as String, color as Number, fonts as Array, x as Number, y as Number,
            w as Number, h as Number) as Boolean {
        var font = fonts[fonts.size() - 1] as Graphics.FontType;
        var t = null;
        for (var i = 0; i < fonts.size() && t == null; i++) {
            t = fits(s, fonts[i] as Graphics.FontType, w, h);
            if (t != null) {
                font = fonts[i] as Graphics.FontType;
            }
        }
        var cut = t == null;
        if (cut) {
            t = Graphics.fitTextToArea(s, font, w, h, true);
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + w / 2, y + h / 2, font, t == null ? "" : t, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        return cut;
    }

    // The text wrapped to the box, or null when it does not fit whole. fitTextToArea cuts with an
    // ellipsis even when asked not to (seen on SDK 9.3), so the wrapped text must keep every
    // non-space character of the original.
    function fits(s as String, font as Graphics.FontType, w as Number, h as Number) as String? {
        var t = Graphics.fitTextToArea(s, font, w, h, false);
        return t != null && ink(t) == ink(s) ? t : null;
    }

    function ink(s as String) as Number {
        var n = 0;
        var chars = s.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            if (!Note.isSpace(chars[i])) {
                n++;
            }
        }
        return n;
    }

    // The largest font in which every text fits the box.
    function bestFont(texts as Array, fonts as Array, w as Number, h as Number) as Graphics.FontType {
        for (var i = 0; i < fonts.size(); i++) {
            var ok = true;
            for (var j = 0; j < texts.size() && ok; j++) {
                var s = texts[j] as String;
                ok = s.length() == 0 || fits(s, fonts[i] as Graphics.FontType, w, h) != null;
            }
            if (ok) {
                return fonts[i] as Graphics.FontType;
            }
        }
        return fonts[fonts.size() - 1] as Graphics.FontType;
    }

    // Page dots on the right edge.
    function dots(dc as Graphics.Dc, page as Number, n as Number) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var r = w / 90 + 1;
        var gap = 3 * r;
        var y0 = h / 2 - (n - 1) * gap / 2;
        for (var i = 0; i < n; i++) {
            dc.setColor(i == page ? Style.TEXT : Style.DIM, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(w - 3 * r, y0 + i * gap, r);
        }
    }

    function workoutLine(wo, fallback as String) as String {
        if (!(wo instanceof Array) || wo.size() == 0) {
            return fallback;
        }
        var s = "";
        for (var i = 0; i < wo.size(); i++) {
            s = i == 0 ? wo[i] as String : s + ", " + wo[i];
        }
        return s;
    }
}
