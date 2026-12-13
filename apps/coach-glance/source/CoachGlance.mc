import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// The glance: form in its zone colour with the status dot of the coach note, a 14-day
// fitness/fatigue sparkline, and the note's headline (or today's planned workout).
(:glance)
class CoachGlance extends WatchUi.GlanceView {
    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_TRANSPARENT);
        dc.clear();
        var f = Feed.load();
        var top = h * 28 / 100;
        var bottom = h * 74 / 100;
        if (f == null) {
            dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(0, top, Graphics.FONT_GLANCE, "COACH", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            var st = Feed.status();
            dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(0, bottom, Graphics.FONT_GLANCE, st == null ? "open to sync" : st,
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
        var n = f["n0"] as Dictionary?;
        var form = Feed.form(f);

        // Row 1: status dot, FORM label, the number.
        var x = 0;
        if (n != null && n["s"] != null) {
            var r = h / 11;
            dc.setColor(Style.statusColor(n["s"]), Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(r, top, r);
            x = 3 * r;
        }
        dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, top, Graphics.FONT_GLANCE, "FORM ", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        x += dc.getTextWidthInPixels("FORM ", Graphics.FONT_GLANCE);
        dc.setColor(Style.formColor(form), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, top, Graphics.FONT_GLANCE_NUMBER, form == null ? "--" : Style.signed(form),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        // Sparkline, right 38 %, last 14 days.
        var sw = w * 38 / 100;
        var sx = w - sw;
        var ctl = f["ctl"] as Array;
        Style.lines(dc, sx, h * 8 / 100, sw, h * 42 / 100, [ctl, f["atl"]],
            [Style.FITNESS, Style.FATIGUE], [3, 2], ctl.size() - 14);

        // Row 2: headline, else the planned workout, else a quiet default.
        var line = n != null ? Note.str(n["h"]) : "";
        if (line.length() == 0) {
            var wo = f["w0"];
            line = wo instanceof Array && wo.size() > 0 ? wo[0] as String : "no note today";
        }
        dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, bottom, Graphics.FONT_GLANCE, fit(dc, line, w), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Shortens a line with an ellipsis until it fits the width.
    static function fit(dc as Graphics.Dc, s as String, w as Number) as String {
        if (dc.getTextWidthInPixels(s, Graphics.FONT_GLANCE) <= w) {
            return s;
        }
        var n = s.length();
        while (n > 1 && dc.getTextWidthInPixels((s.substring(0, n) as String) + "…", Graphics.FONT_GLANCE) > w) {
            n--;
        }
        return (s.substring(0, n) as String) + "…";
    }
}
