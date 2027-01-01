import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// The start screen: six weeks of fitness and fatigue, today's numbers, and the coming week as a
// strip of bars: height = planned training load, colour = sport, the dot above = the coach note's
// status. UP/DOWN or a swipe moves the frame from day to day and to the chart, a tap anywhere on the
// strip picks a day, START or a tap on the picked day opens it, and START on the chart or a tap on
// the chart or numbers above the strip opens the stats screen. From 18:00 the frame starts on tomorrow.
class CoachView extends WatchUi.View {
    // UP from the first day and DOWN from the last reach the chart, so the stats open without a touch screen.
    static const CHART = -1;
    // The framed stop: CHART or a day, 0 = today.
    var day as Number = 0;
    var syncing as Boolean = false;
    private var _fetcher as Fetcher?;
    private var _stats as StatsFetch?;
    // The strip's geometry, for taps: centre of the first column, spacing, top and bottom.
    private var _x0 as Number = 0;
    private var _gap as Number = 1;
    private var _top as Number = 0;
    private var _bottom as Number = 0;

    function initialize() {
        View.initialize();
        day = System.getClockTime().hour >= 18 ? 1 : 0;
    }

    function onShow() as Void {
        var what = Due.open(Feed.load(), Time.now().value(), System.getClockTime().hour, Due.lastActivity());
        if (what == Due.NONE) {
            prefetch();
        } else {
            sync(what);
        }
    }

    // Loads the stats screen's year while the week is on screen, so a tap on the chart shows
    // today's numbers at once. Only in the app, after the feed: the background has no memory for it.
    function prefetch() as Void {
        if (_stats != null || _fetcher != null || Stats.fresh(Stats.load())) {
            return;
        }
        _stats = new StatsFetch(method(:onStats));
        (_stats as StatsFetch).start(false);
    }

    function onStats(ok as Boolean, msg as String) as Void {
        _stats = null;
    }

    // MENU, Refresh: everything, whatever Due says.
    function refresh() as Void {
        sync(Due.FULL);
    }

    private function sync(what as Number) as Void {
        if (syncing) {
            return;
        }
        syncing = true;
        _fetcher = new Fetcher(method(:onFetched));
        (_fetcher as Fetcher).start(what);
        WatchUi.requestUpdate();
    }

    function onFetched(ok as Boolean, msg as String) as Void {
        syncing = false;
        _fetcher = null;
        if (ok) {
            Publish.after(false);  // the user is looking already: record, don't buzz
            prefetch();
        }
        WatchUi.requestUpdate();
    }

    function step(by as Number) as Void {
        day = (day - CHART + by + Feed.WEEK + 1) % (Feed.WEEK + 1) + CHART;
        WatchUi.requestUpdate();
    }

    // The day whose column holds a tap, or -1 when the tap is not on the strip. The strip is the
    // whole band from the status dots to the headline under it, each column as wide as its share,
    // so a fingertip need not hit a bar.
    function dayAt(x as Number, y as Number) as Number {
        if (y < _top || y > _bottom) {
            return -1;
        }
        var i = Math.floor((x - _x0 + _gap / 2).toFloat() / _gap).toNumber();
        return i >= 0 && i < Feed.WEEK ? i : -1;
    }

    // A tap above the strip: on the chart and the numbers.
    function aboveStrip(y as Number) as Boolean {
        return y < _top;
    }

    function hasFeed() as Boolean {
        return Access.any() && Feed.load() != null;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Style.TEXT, Graphics.COLOR_BLACK);
        dc.clear();
        var f = Feed.load();
        if (f == null || !Access.any()) {  // values from a version with an API key do not show without a sign-in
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
        // The numbers sit above the HRV line at 59 %; where the fonts are large for the screen they
        // move up and the chart gives way.
        var small = dc.getFontHeight(Graphics.FONT_SMALL);
        var statY = h * 59 / 100 - dc.getFontHeight(Graphics.FONT_XTINY) * 85 / 100 - small * 62 / 100;
        if (statY > h * 46 / 100) { statY = h * 46 / 100; }
        var chart = statY - small * 45 / 100 - h * 17 / 100;
        if (chart > h * 22 / 100) { chart = h * 22 / 100; }
        Style.lines(dc, w * 15 / 100, h * 17 / 100, w * 70 / 100, chart, [f["ctl"], f["atl"]],
            [Style.FITNESS, Style.FATIGUE], [3, 2], 0);

        var fit = Feed.last(f["ctl"]);
        var fat = Feed.last(f["atl"]);
        var form = Feed.form(f);
        stat(dc, w * 27 / 100, statY, fit == null ? "--" : fit.toString(), "fitness", Style.FITNESS);
        stat(dc, w * 50 / 100, statY, fat == null ? "--" : fat.toString(), "fatigue", Style.FATIGUE);
        stat(dc, w * 73 / 100, statY, form == null ? "--" : Style.signed(form), "form", Style.formColor(form));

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
        if (day == CHART) {
            dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(w / 200 + 1);
            dc.drawRoundedRectangle(w * 13 / 100, h * 15 / 100, w * 74 / 100, chart + h * 4 / 100, w / 16);
            dc.setPenWidth(1);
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

    // The week strip: per day a bar (height = planned load, colour = sport; a stub on a rest day),
    // the coach note's status as a dot above it, the weekday under it, a frame around the chosen
    // day, and that day's headline below the strip.
    private function week(dc as Graphics.Dc, f as Dictionary) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        _gap = w * 105 / 1000;
        _x0 = w / 2 - 3 * _gap;
        var base = h * 77 / 100;
        var tall = h * 9 / 100;
        var dotY = base - tall - h * 3 / 100;
        var labelY = base + h * 35 / 1000;
        var r = w / 110 + 1;
        var bw = _gap * 55 / 100;
        _top = dotY - 2 * r - h / 50;
        _bottom = h * 91 / 100;

        // One scale for the week, at least 60 so a light week does not look heavy.
        var age = Feed.age(f);
        var days = new [Feed.WEEK] as Array<Array>;
        var most = 60;
        for (var i = 0; i < Feed.WEEK; i++) {
            days[i] = Feed.dayAt(f, i, age);
            var x = (days[i][2] as Array)[1] as Number;
            if (x > most) { most = x; }
        }
        for (var i = 0; i < Feed.WEEK; i++) {
            var d = days[i];
            var n = d[0] as Dictionary?;
            var k = d[2] as Array;
            var load = k[1] as Number;
            var x = _x0 + i * _gap;
            if (i == day) {
                dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(w / 200 + 1);
                dc.drawRoundedRectangle(x - _gap / 2 + 1, dotY - r - h / 60, _gap - 2,
                    labelY + dc.getFontHeight(Graphics.FONT_XTINY) * 45 / 100 - (dotY - r - h / 60), r);
                dc.setPenWidth(1);
            }
            if ((d[1] as Array).size() > 0) {
                var bh = load * tall / most;
                if (bh < h / 50) { bh = h / 50; }
                dc.setColor(Style.sportColor(k[0]), Graphics.COLOR_TRANSPARENT);
                dc.fillRoundedRectangle(x - bw / 2, base - bh, bw, bh, bw / 4);
            } else {
                dc.setColor(Style.DIM, Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - bw / 2, base - h / 120 - 1, bw, h / 120 + 1);
            }
            if (n != null) {
                dc.setColor(n["s"] != null ? Style.statusColor(n["s"]) : Style.GREY, Graphics.COLOR_TRANSPARENT);
                if (n["s"] != null) {
                    dc.fillCircle(x, dotY, r);
                } else {
                    dc.drawCircle(x, dotY, r);
                }
            }
            dc.setColor(i == day ? Style.TEXT : Style.GREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x, labelY, Graphics.FONT_XTINY, weekday(i).substring(0, 2) as String,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        var line = noUpKey() ? "hold: menu" : "START: stats";
        if (day != CHART) {
            var d = days[day];
            var n = d[0] as Dictionary?;
            line = n != null ? Note.str(n["h"]) : "";
            if (line.length() == 0) {
                line = Pages.workoutLine(d[1], "Rest day");
            }
        }
        dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 87 / 100, Graphics.FONT_XTINY, Style.fit(dc, line, Graphics.FONT_XTINY, w * 62 / 100),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Without an UP key to hold, the screen names the long press. It opens the menu on all of these
    // watches, also where MENU is another key (hold BACK on Venu 2 and 3, a key of its own on Approach S70).
    static function noUpKey() as Boolean {
        return (System.getDeviceSettings().inputButtons & System.BUTTON_INPUT_UP) == 0;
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
        if (!Access.any()) {
            st = noUpKey() ? "START: sign in with Intervals.icu. Hold the screen: menu."
                : "Press START to sign in with Intervals.icu.";
        }
        dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 40 / 100, Graphics.FONT_MEDIUM, "Coach Glance", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        Pages.text(dc, syncing ? "Syncing with Intervals.icu…" : (st == null ? "START, Refresh loads your data." : st),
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
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 945 / 1000, Graphics.FONT_XTINY,
            Style.fit(dc, text, Graphics.FONT_XTINY, dc.getWidth() * 50 / 100),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
