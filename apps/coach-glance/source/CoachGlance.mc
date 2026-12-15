import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The glance: form in its zone colour with the status dot of the coach note, a 14-day
// fitness/fatigue sparkline, and the note's headline (from 18:00 tomorrow's). It reads only the
// small Summary the fetch stores, never the feed, so it draws at once in the widget loop.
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
        var g = Application.Storage.getValue("g");
        var top = h * 28 / 100;
        var bottom = h * 74 / 100;
        if (!(g instanceof Dictionary)) {
            var st = Application.Storage.getValue("status");
            dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(0, top, Graphics.FONT_GLANCE, "COACH", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(0, bottom, Graphics.FONT_GLANCE, st instanceof String ? st : "open to sync",
                Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
        // From 18:00 the evening is about tomorrow, when the coach has written for it.
        var i = System.getClockTime().hour >= 18 && g["l1"] instanceof String && (g["l1"] as String).length() > 0 ? 1 : 0;
        var s = g["s" + i];
        var form = g["f"] as Number?;

        // Row 1: status dot, FORM label, the number.
        var x = 0;
        if (s != null) {
            var r = h / 11;
            dc.setColor(Style.statusColor(s), Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(r, top, r);
            x = 3 * r;
        }
        dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, top, Graphics.FONT_GLANCE, "FORM ", Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        x += dc.getTextWidthInPixels("FORM ", Graphics.FONT_GLANCE);
        dc.setColor(Style.formColor(form), Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, top, Graphics.FONT_GLANCE_NUMBER, form == null ? "--" : Style.signed(form),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        // Sparkline, right 38 %.
        var sw = w * 38 / 100;
        Style.lines(dc, w - sw, h * 8 / 100, sw, h * 42 / 100, [g["c"], g["a"]],
            [Style.FITNESS, Style.FATIGUE], [3, 2], 0);

        // Row 2: the day's line.
        var line = g["l" + i] instanceof String ? g["l" + i] as String : "";
        if (i == 1) {
            line = "Tmrw: " + line;
        }
        dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, bottom, Graphics.FONT_GLANCE, Style.fit(dc, line, Graphics.FONT_GLANCE, w),
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
