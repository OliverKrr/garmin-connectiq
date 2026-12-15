import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// The start screen: six weeks of fitness and fatigue, today's numbers, and the coming week as a
// row of dots coloured by each day's coach note. UP/DOWN (or a swipe) moves the ring from day to
// day, START (or a tap) opens the day. From 18:00 the ring starts on tomorrow.
class CoachView extends WatchUi.View {
    var day as Number = 0;
    var syncing as Boolean = false;
    private var _fetcher as Fetcher?;
    // The strip's geometry, for taps: centre of the first dot, spacing, row y.
    private var _x0 as Number = 0;
    private var _gap as Number = 1;
    private var _y as Number = 0;

    function initialize() {
        View.initialize();
        day = System.getClockTime().hour >= 18 ? 1 : 0;
    }

    function onShow() as Void {
        var f = Feed.load();
        var stale = f == null || Feed.age(f) != 0 || Time.now().value() - (f["t"] as Number) > 600;
        if (stale) {
            refresh();
        }
    }

    function refresh() as Void {
        if (syncing) {
            return;
        }
        syncing = true;
        _fetcher = new Fetcher(method(:onFetched));
        (_fetcher as Fetcher).start();
        WatchUi.requestUpdate();
    }

    function onFetched(ok as Boolean, msg as String) as Void {
        syncing = false;
        _fetcher = null;
        if (ok) {
            Publish.after(false);  // the user is looking already: record, don't buzz
        }
        WatchUi.requestUpdate();
    }

    function step(by as Number) as Void {
        day = (day + by + Feed.WEEK) % Feed.WEEK;
        WatchUi.requestUpdate();
    }

    // The day whose dot is nearest to a tap at x, or -1 when the tap is not on the strip.
    function dayAt(x as Number, y as Number) as Number {
        if (y < _y - _gap || y > _y + _gap) {
            return -1;
        }
        var i = ((x - _x0 + _gap / 2) / _gap).toNumber();
        return i >= 0 && i < Feed.WEEK ? i : -1;
    }

    function hasFeed() as Boolean {
        return Feed.load() != null;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Style.TEXT, Graphics.COLOR_BLACK);
        dc.clear();
        var f = Feed.load();
        if (f == null) {
            empty(dc);
            return;
        }
        load(dc, f);
        week(dc, f);
        footer(dc, f);
    }

    private function load(dc as Graphics.Dc, f as Dictionary) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var ramp = f["ramp"];
        var title = ramp instanceof Float ? "RAMP " + (ramp >= 0 ? "+" : "") + ramp.format("%.1f") : "6 WEEKS";
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 11 / 100, Graphics.FONT_XTINY, title, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        Style.lines(dc, w * 15 / 100, h * 17 / 100, w * 70 / 100, h * 22 / 100, [f["ctl"], f["atl"]],
            [Style.FITNESS, Style.FATIGUE], [3, 2], 0);

        var fit = Feed.last(f["ctl"]);
        var fat = Feed.last(f["atl"]);
        var form = Feed.form(f);
        stat(dc, w * 27 / 100, h * 46 / 100, fit == null ? "--" : fit.toString(), "fitness", Style.FITNESS);
        stat(dc, w * 50 / 100, h * 46 / 100, fat == null ? "--" : fat.toString(), "fatigue", Style.FATIGUE);
        stat(dc, w * 73 / 100, h * 46 / 100, form == null ? "--" : Style.signed(form), "form", Style.formColor(form));

        // HRV as 7-day mean against the 28-day mean, the way the coach reads it.
        var line = "";
        var hrv7 = Feed.mean(f["hrv"], 7);
        var hrv28 = Feed.mean(f["hrv"], 28);
        if (hrv7 != null && hrv28 != null) {
            line = "HRV " + hrv7 + " (" + hrv28 + ")";
        }
        var rhr = Feed.last(f["rhr"]);
        if (rhr != null) {
            line = line.length() > 0 ? line + " · RHR " + rhr : "RHR " + rhr;
        }
        dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 59 / 100, Graphics.FONT_XTINY, line, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function stat(dc as Graphics.Dc, x as Number, y as Number, value as String, label as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_SMALL, value, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + dc.getFontHeight(Graphics.FONT_SMALL) * 62 / 100, Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The week strip: one dot per day, its weekday under it, and the chosen day's line below.
    private function week(dc as Graphics.Dc, f as Dictionary) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        _gap = w * 105 / 1000;
        _x0 = w / 2 - 3 * _gap;
        _y = h * 70 / 100;
        var r = w * 26 / 1000 + 1;
        for (var i = 0; i < Feed.WEEK; i++) {
            var d = Feed.dayOf(f, i);
            var x = _x0 + i * _gap;
            dc.setColor(dotColor(d), Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, _y, r);
            if (i == day) {
                dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(w / 140 + 1);
                dc.drawCircle(x, _y, r + w / 70 + 1);
                dc.setPenWidth(1);
            }
            dc.setColor(i == day ? Style.TEXT : Style.GREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, _y + r * 2 + h / 40, Graphics.FONT_XTINY, weekday(i).substring(0, 2) as String,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        var d = Feed.dayOf(f, day);
        var n = d[0] as Dictionary?;
        var line = n != null ? Note.str(n["h"]) : "";
        if (line.length() == 0) {
            line = Pages.workoutLine(d[1], "Rest day");
        }
        dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 85 / 100, Graphics.FONT_XTINY, Style.fit(dc, line, Graphics.FONT_XTINY, w * 66 / 100),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The coach's status colour; grey for a day with only a planned workout; dim for nothing.
    private function dotColor(d as Array) as Number {
        var n = d[0] as Dictionary?;
        if (n != null && n["s"] != null) {
            return Style.statusColor(n["s"]);
        }
        if (n != null || (d[1] as Array).size() > 0) {
            return Style.GREY;
        }
        return Style.DIM;
    }

    // Short weekday name of today + offset in the watch's language, e.g. "Mon".
    static function weekday(offset as Number) as String {
        var m = Time.today().add(new Time.Duration(offset * 86400));
        return Gregorian.info(m, Time.FORMAT_MEDIUM).day_of_week as String;
    }

    private function empty(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var st = Feed.status();
        dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 40 / 100, Graphics.FONT_MEDIUM, "Coach Glance", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        Pages.text(dc, syncing ? "Syncing with Intervals.icu…" : (st == null ? "Add your Intervals.icu API key in the app settings (Garmin Connect)." : st),
            Style.SOFT, [Graphics.FONT_SMALL, Graphics.FONT_XTINY], w * 15 / 100, h * 50 / 100, w * 70 / 100, h * 30 / 100);
    }

    // Bottom line: syncing, the last error, or how old the data is.
    private function footer(dc as Graphics.Dc, f as Dictionary) as Void {
        var text;
        var st = Feed.status();
        if (syncing) {
            text = "syncing…";
        } else if (st != null && !st.equals("ok")) {
            text = st;
        } else {
            var mins = (Time.now().value() - (f["t"] as Number)) / 60;
            text = mins < 1 ? "just now" : (mins < 60 ? mins + " min ago" : (mins / 60) + " h ago");
        }
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 93 / 100, Graphics.FONT_XTINY,
            Style.fit(dc, text, Graphics.FONT_XTINY, dc.getWidth() * 50 / 100),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
