import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Drawing helpers shared by the views. Positions are fractions of the screen so one layout serves the
// 416-466 px AMOLED and the 260-280 px MIP rounds.
module Pages {
    const FLOOR = 0x6FA8DC;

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
