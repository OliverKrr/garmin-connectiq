import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// The stats screen, opened by a tap on the week screen's chart or from the menu. Four pages:
//   0 fitness and fatigue, with form under them in Intervals.icu's zones
//   1 training load per week, this week's planned rest on top, the 4-week average
//   2 hours per week by sport, with each sport's weekly average over the range
//   3 HRV and resting HR against the normal range (mean +- 1 SD of the last 6 weeks' days)
// A tap or START zooms the page out: 6 weeks (pages 0 and 3: daily, from the feed), 3 months,
// 6 months, 1 year (weekly). Every page keeps its own range while the screen is open.
// UP/DOWN or swipes turn the pages, BACK or a swipe right returns to the week. The year shows
// from Storage at once; it is fetched again when older than Stats.MAX_AGE (the week screen
// usually did that already, see CoachView.prefetch) and the pages redraw when it arrives.
class StatsView extends WatchUi.View {
    const PAGES = 4;
    // Weeks shown per zoom step; 0 = the feed's 42 daily values.
    const RANGES = [0, 13, 26, 52];
    const RANGE_NAMES = ["6 WEEKS", "3 MONTHS", "6 MONTHS", "1 YEAR"];

    var page as Number = 0;
    // The zoom step of each page.
    var ranges as Array<Number> = [0, 1, 1, 0];
    private var _fetch as StatsFetch?;
    private var _error as String? = null;

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        if (!Stats.fresh(Stats.load())) {
            fetch(false);
        }
    }

    // all = the whole year again instead of the recent weeks (MENU).
    function fetch(all as Boolean) as Void {
        if (_fetch != null) {
            return;
        }
        _error = null;
        _fetch = new StatsFetch(method(:onFetched));
        (_fetch as StatsFetch).start(all);
        WatchUi.requestUpdate();
    }

    function onFetched(ok as Boolean, msg as String) as Void {
        _fetch = null;
        _error = ok ? null : msg;
        WatchUi.requestUpdate();
    }

    function flip(by as Number) as Void {
        page = (page + by + PAGES) % PAGES;
        WatchUi.requestUpdate();
    }

    function zoom() as Void {
        ranges[page] = (ranges[page] + 1) % RANGES.size();
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Style.TEXT, Graphics.COLOR_BLACK);
        dc.clear();
        if (page == 0) {
            fitness(dc);
        } else if (page == 1) {
            weekly(dc);
        } else if (page == 2) {
            volume(dc);
        } else {
            wellness(dc);
        }
        dots(dc);
    }

    // ---- page 0: fitness, fatigue, form ------------------------------------------------------

    private function fitness(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var range = ranges[0];
        title(dc, "FITNESS " + RANGE_NAMES[range]);
        var ctl;
        var atl;
        if (range == 0) {
            var f = Feed.load();
            ctl = f != null ? f["ctl"] : null;
            atl = f != null ? f["atl"] : null;
        } else {
            var s = Stats.load();
            ctl = s != null ? Stats.tail(s["ctl"], RANGES[range]) : null;
            atl = s != null ? Stats.tail(s["atl"], RANGES[range]) : null;
        }
        if (!(ctl instanceof Array) || !(atl instanceof Array) || first(ctl as Array) < 0) {
            waiting(dc);
            return;
        }
        var c = ctl as Array<Number>;
        var a = atl as Array<Number>;
        var x = w * 14 / 100;
        var cw = w * 72 / 100;
        var lohi = bounds([c, a]);
        grid(dc, x, h * 19 / 100, cw, h * 28 / 100, lohi);
        line(dc, a, x, h * 19 / 100, cw, h * 28 / 100, lohi, Style.FATIGUE, 2);
        line(dc, c, x, h * 19 / 100, cw, h * 28 / 100, lohi, Style.FITNESS, 3);
        formChart(dc, c, a, x, h * 50 / 100, cw, h * 11 / 100);

        var fit = Feed.last(c);
        var start = first(c);
        var form = lastForm(c, a);
        var y = h * 69 / 100;
        value(dc, w * 25 / 100, y, fit == null ? "--" : fit.toString(), "fitness", Style.FITNESS);
        value(dc, w * 50 / 100, y, Feed.last(a) == null ? "--" : (Feed.last(a) as Number).toString(), "fatigue", Style.FATIGUE);
        value(dc, w * 75 / 100, y, form == null ? "--" : Style.signed(form), "form", Style.formColor(form));
        if (fit != null && start >= 0) {
            dc.setColor(Style.FITNESS, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 85 / 100, Graphics.FONT_XTINY,
                Style.fit(dc, Style.signed(fit - start) + " in " + RANGE_NAMES[range].toLower(), Graphics.FONT_XTINY, w * 64 / 100),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Form = fitness - fatigue on a fixed scale (-40..+30) over Intervals.icu's zone bands.
    private function formChart(dc as Graphics.Dc, c as Array<Number>, a as Array<Number>,
            x as Number, y as Number, w as Number, h as Number) as Void {
        var top = 30;
        var bottom = -40;
        var bands = [[30, 20, 0x3A3416], [20, 5, 0x16304A], [5, -10, 0x26292E], [-10, -30, 0x173A22], [-30, -40, 0x3A1A1A]];
        for (var i = 0; i < bands.size(); i++) {
            var b = bands[i] as Array<Number>;
            var y0 = y + (top - b[0]) * h / (top - bottom);
            var y1 = y + (top - b[1]) * h / (top - bottom);
            dc.setColor(b[2], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y0, w, y1 - y0);
        }
        var n = c.size();
        if (n < 2) {
            return;
        }
        dc.setPenWidth(2);
        var px = -1;
        var py = -1;
        for (var i = 0; i < n; i++) {
            if (c[i] < 0 || a[i] < 0) {
                px = -1;
                continue;
            }
            var v = c[i] - a[i];
            if (v > top) { v = top; }
            if (v < bottom) { v = bottom; }
            var cx = x + i * (w - 1) / (n - 1);
            var cy = y + (top - v) * (h - 1) / (top - bottom);
            if (px >= 0) {
                dc.setColor(Style.formColor(c[i] - a[i]), Graphics.COLOR_TRANSPARENT);
                dc.drawLine(px, py, cx, cy);
            }
            px = cx;
            py = cy;
        }
        dc.setPenWidth(1);
    }

    private function lastForm(c as Array<Number>, a as Array<Number>) as Number? {
        for (var i = c.size() - 1; i >= 0; i--) {
            if (c[i] >= 0 && a[i] >= 0) {
                return c[i] - a[i];
            }
        }
        return null;
    }

    // ---- page 1: weekly load ----------------------------------------------------------------

    private function weekly(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var range = ranges[1];
        title(dc, "LOAD " + RANGE_NAMES[range]);
        var s = Stats.load();
        if (s == null || !(s["load"] instanceof Array)) {
            waiting(dc);
            return;
        }
        var n = range == 0 ? 6 : RANGES[range];
        var load = Stats.tail(s["load"], n);
        n = load.size();
        var done = load[n - 1] < 0 ? 0 : load[n - 1];
        var planned = Stats.plannedRest(Feed.load());
        var avg = Stats.avgLoad(s["load"], 4);
        var most = 100;
        for (var i = 0; i < n; i++) {
            if (load[i] > most) { most = load[i]; }
        }
        if (done + planned > most) { most = done + planned; }
        if (avg != null && avg > most) { most = avg; }

        var x = w * 15 / 100;
        var cw = w * 70 / 100;
        var base = h * 62 / 100;
        var tall = h * 40 / 100;
        // Up to 52 bars: the slots share the width without rounding each one down.
        var bw = cw * 70 / 100 / n;
        if (bw < 2) { bw = 2; }
        for (var i = 0; i < n; i++) {
            var bx = x + (2 * i + 1) * cw / (2 * n) - bw / 2;
            var v = load[i] < 0 ? 0 : load[i];
            var bh = v * tall / most;
            if (i == n - 1) {
                if (planned > 0) {
                    var ph = planned * tall / most;
                    dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
                    dc.drawRoundedRectangle(bx, base - bh - ph, bw, ph, bw / 4);
                }
                dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
            } else {
                dc.setColor(Style.FITNESS, Graphics.COLOR_TRANSPARENT);
            }
            if (bh > 0) {
                dc.fillRoundedRectangle(bx, base - bh, bw, bh, bw / 4);
            }
        }
        dc.setColor(Style.DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x, base, x + cw, base);
        if (avg != null && range >= 2) {
            // Many thin bars: the 4-week average as a curve, up to the last complete week.
            var roll = Stats.tail(Stats.rolling(s["load"], 4), n);
            roll[n - 1] = -1;
            line(dc, roll, x + cw / (2 * n), base - tall, cw - cw / n, tall, [0, most], Style.AMBER, 2);
        } else if (avg != null) {
            var ay = base - avg * tall / most;
            dc.setColor(Style.AMBER, Graphics.COLOR_TRANSPARENT);
            for (var px = x; px < x + cw; px += w / 40) {
                dc.drawLine(px, ay, px + w / 80, ay);
            }
        }
        span(dc, x, base + h * 4 / 100, cw, n);

        dc.setColor(Style.TEXT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 73 / 100, Graphics.FONT_SMALL, "this week " + done,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        var last = n >= 2 && load[n - 2] >= 0 ? "last " + load[n - 2] : "";
        var sub = (planned > 0 ? "+" + planned + " planned" : "") + (planned > 0 && last.length() > 0 ? " · " : "") + last;
        dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 81 / 100, Graphics.FONT_XTINY, Style.fit(dc, sub, Graphics.FONT_XTINY, w * 76 / 100),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        if (_fetch != null || _error != null) {
            footer(dc);
        } else if (avg != null) {
            dc.setColor(Style.AMBER, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 88 / 100, Graphics.FONT_XTINY, "4-week avg " + avg, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // Under a weekly bar chart of n weeks: where it starts, and that it ends now.
    private function span(dc as Graphics.Dc, x as Number, y as Number, w as Number, n as Number) as Void {
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, Graphics.FONT_XTINY, mondayLabel(n - 1), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(x + w, y, Graphics.FONT_XTINY, "now", Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // "6 Oct", or "Oct 2025" from half a year back: the Monday `weeksBack` weeks before this week's.
    // Taken at noon, so a clock change in between cannot move it to the day before.
    private function mondayLabel(weeksBack as Number) as String {
        var m = Time.today().add(new Time.Duration(-(Stats.sinceMonday() + weeksBack * 7) * 86400 + 43200));
        var g = Gregorian.info(m, Time.FORMAT_MEDIUM);
        return weeksBack > 26 ? g.month + " " + g.year : g.day + " " + g.month;
    }

    // ---- page 2: volume per sport ------------------------------------------------------------

    private function volume(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var range = ranges[2];
        title(dc, "VOLUME " + RANGE_NAMES[range]);
        var s = Stats.load();
        if (s == null || !(s["v"] instanceof Dictionary)) {
            waiting(dc);
            return;
        }
        var v = s["v"] as Dictionary;
        var n = range == 0 ? 6 : RANGES[range];
        var all = Stats.tail(Stats.volume(v), n);
        n = all.size();
        var most = 60;
        for (var i = 0; i < n; i++) {
            if (all[i] > most) { most = all[i]; }
        }

        var x = w * 15 / 100;
        var cw = w * 70 / 100;
        var base = h * 56 / 100;
        var tall = h * 37 / 100;
        var bw = cw * 70 / 100 / n;
        if (bw < 2) { bw = 2; }
        var sums = new [n] as Array<Number>;
        for (var i = 0; i < n; i++) {
            sums[i] = 0;
        }
        var shown = [] as Array<Number>;
        for (var k = 0; k < Stats.SPORTS.size(); k++) {
            var a = Stats.tail(v[Stats.SPORTS[k]], n);
            var any = false;
            dc.setColor(Style.sportColor(Stats.SPORTS[k]), Graphics.COLOR_TRANSPARENT);
            for (var i = 0; i < n; i++) {
                if (a[i] <= 0) {
                    continue;
                }
                any = true;
                // Both ends from the running sum, so rounding leaves no gaps in the stack.
                var y1 = base - sums[i] * tall / most;
                sums[i] = sums[i] + a[i];
                var y0 = base - sums[i] * tall / most;
                dc.fillRectangle(x + (2 * i + 1) * cw / (2 * n) - bw / 2, y0, bw, y1 - y0);
            }
            if (any) {
                shown.add(k);
            }
        }
        dc.setColor(Style.DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x, base, x + cw, base);
        span(dc, x, base + h * 4 / 100, cw, n);

        dc.setColor(Style.SOFT, Graphics.COLOR_TRANSPARENT);
        var text = "this week " + hours(all[n - 1]) + (n >= 2 ? " · last " + hours(all[n - 2]) : "");
        dc.drawText(w / 2, h * 67 / 100, Graphics.FONT_XTINY, Style.fit(dc, text, Graphics.FONT_XTINY, w * 86 / 100),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // The columns double as the chart's legend.
        var avg = Stats.avgVolume(v, n);
        var names = ["run", "bike", "gym", "other"];
        var col = w * 20 / 100;
        var font = Graphics.FONT_SMALL;
        for (var i = 0; i < shown.size(); i++) {
            if (dc.getTextWidthInPixels(hours(avg[shown[i]]), font) > col * 80 / 100) {
                font = Graphics.FONT_XTINY;
            }
        }
        for (var i = 0; i < shown.size(); i++) {
            var k = shown[i];
            valueIn(dc, w / 2 + (2 * i + 1 - shown.size()) * col / 2, h * 75 / 100, hours(avg[k]), names[k],
                Style.sportColor(Stats.SPORTS[k]), font);
        }
        if (_fetch != null || _error != null) {
            footer(dc);
        } else if (shown.size() > 0) {
            hint(dc, "average per week");
        }
    }

    // Minutes as "5:20".
    private function hours(m as Number) as String {
        return (m / 60) + ":" + (m % 60).format("%02d");
    }

    // ---- page 3: HRV and resting HR ---------------------------------------------------------

    private function wellness(dc as Graphics.Dc) as Void {
        var h = dc.getHeight();
        var range = ranges[3];
        title(dc, "HRV " + RANGE_NAMES[range]);
        var f = Feed.load();
        if (f == null) {
            waiting(dc);
            return;
        }
        var s = null;
        if (range > 0) {
            s = Stats.load();
            if (s == null) {
                waiting(dc);
                return;
            }
        }
        var n = RANGES[range];
        trend(dc, f["hrv"], s == null ? null : Stats.tail(s["hrv"], n), "HRV", 0x4CD9A0, false, h * 19 / 100);
        trend(dc, f["rhr"], s == null ? null : Stats.tail(s["rhr"], n), "RHR", 0xFF8A65, true, h * 52 / 100);
        if (range > 0 && (_fetch != null || _error != null)) {
            footer(dc);
        } else {
            hint(dc, "band: normal");
        }
    }

    // One series: the normal band (mean +- 1 SD of the 42 days), over it the days thin and their
    // 7-day mean thick, or the weekly means when `weeks` is given, and a line of text. The band and
    // the text always describe now, so a longer range shows how the past compares. highBad: above the band is the warning side (resting HR).
    private function trend(dc as Graphics.Dc, series, weeks as Array<Number>?, name as String, color as Number,
            highBad as Boolean, y as Number) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var x = w * 14 / 100;
        var cw = w * 72 / 100;
        var ch = h * 17 / 100;
        var ty = y + ch + h * 5 / 100;
        var ms = Stats.meanSd(series);
        if (!(series instanceof Array) || ms == null) {
            dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, y + ch / 2, Graphics.FONT_XTINY, name + ": no data in 6 weeks", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
        var a = series as Array<Number>;
        var roll = Stats.rolling(a, 7);
        var lo = (ms[0] - ms[1] + 0.5).toNumber();
        var hi = (ms[0] + ms[1] + 0.5).toNumber();
        var lohi = bounds([weeks != null ? weeks : a]);
        if (lo < lohi[0]) { lohi[0] = lo; }
        if (hi > lohi[1]) { lohi[1] = hi; }
        var span = lohi[1] - lohi[0];
        var by0 = y + ch - 1 - (hi - lohi[0]) * (ch - 1) / span;
        var by1 = y + ch - 1 - (lo - lohi[0]) * (ch - 1) / span;
        dc.setColor(Style.DIM, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, by0, cw, by1 - by0 + 1);
        if (weeks != null) {
            line(dc, weeks, x, y, cw, ch, lohi, color, 3);
        } else {
            line(dc, a, x, y, cw, ch, lohi, Style.GREY, 1);
            line(dc, roll, x, y, cw, ch, lohi, color, 3);
        }

        var now = Feed.last(roll);
        var shade = Style.SOFT;
        if (now != null && (highBad ? now > hi : now < lo)) {
            shade = Style.AMBER;
        }
        var text = name + " " + (now == null ? "--" : now.toString()) + "  normal " + lo + "–" + hi;
        dc.setColor(shade, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, ty, Graphics.FONT_XTINY, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ---- shared drawing ---------------------------------------------------------------------

    // [lo, hi] over the present values of the series, at least 6 apart.
    private function bounds(series as Array) as Array<Number> {
        var lo = 9999;
        var hi = -9999;
        for (var s = 0; s < series.size(); s++) {
            var a = series[s] as Array<Number>;
            for (var i = 0; i < a.size(); i++) {
                if (a[i] >= 0) {
                    if (a[i] < lo) { lo = a[i]; }
                    if (a[i] > hi) { hi = a[i]; }
                }
            }
        }
        if (hi < lo) {
            return [0, 6];
        }
        if (hi - lo < 6) {
            hi += 3;
            lo -= 3;
        }
        return [lo, hi];
    }

    // A polyline of a series in a box on the given scale; -1 values leave a gap.
    private function line(dc as Graphics.Dc, a as Array<Number>, x as Number, y as Number, w as Number, h as Number,
            lohi as Array<Number>, color as Number, width as Number) as Void {
        var n = a.size();
        if (n < 2) {
            return;
        }
        var span = lohi[1] - lohi[0];
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        var px = -1;
        var py = -1;
        for (var i = 0; i < n; i++) {
            if (a[i] < 0) {
                px = -1;
                continue;
            }
            var cx = x + i * (w - 1) / (n - 1);
            var cy = y + h - 1 - (a[i] - lohi[0]) * (h - 1) / span;
            if (px >= 0) {
                dc.drawLine(px, py, cx, cy);
            }
            px = cx;
            py = cy;
        }
        dc.setPenWidth(1);
    }

    // A faint line at the scale's low and high, each value written just inside the chart's left
    // edge: outside it, the round screen cuts the top value off.
    private function grid(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number, lohi as Array<Number>) as Void {
        var fh = dc.getFontHeight(Graphics.FONT_XTINY);
        dc.setColor(Style.DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(x, y, x + w, y);
        dc.drawLine(x, y + h - 1, x + w, y + h - 1);
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 2, y + fh / 2, Graphics.FONT_XTINY, lohi[1].toString(), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(x + 2, y + h - 1 - fh / 2, Graphics.FONT_XTINY, lohi[0].toString(), Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The first present value of a series, or -1.
    private function first(a as Array) as Number {
        for (var i = 0; i < a.size(); i++) {
            if (a[i] instanceof Number && a[i] >= 0) {
                return a[i];
            }
        }
        return -1;
    }

    private function title(dc as Graphics.Dc, s as String) as Void {
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 13 / 100, Graphics.FONT_XTINY, s, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function value(dc as Graphics.Dc, x as Number, y as Number, v as String, label as String, color as Number) as Void {
        valueIn(dc, x, y, v, label, color, Graphics.FONT_SMALL);
    }

    private function valueIn(dc as Graphics.Dc, x as Number, y as Number, v as String, label as String, color as Number,
            font as Graphics.FontDefinition) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, v, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y + dc.getFontHeight(Graphics.FONT_SMALL) * 62 / 100, Graphics.FONT_XTINY, label,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function hint(dc as Graphics.Dc, s as String) as Void {
        var w = dc.getWidth();
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, dc.getHeight() * 90 / 100, Graphics.FONT_XTINY, Style.fit(dc, s, Graphics.FONT_XTINY, w * 54 / 100),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Loading or the last error, at the bottom of the pages that use the year.
    private function footer(dc as Graphics.Dc) as Void {
        if (_fetch != null) {
            hint(dc, "loading…");
        } else if (_error != null) {
            hint(dc, _error as String);
        }
    }

    private function waiting(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var s = _fetch != null ? "Loading the year from Intervals.icu…" : (_error != null ? _error as String : "No data yet");
        Pages.text(dc, s, Style.SOFT, [Graphics.FONT_SMALL, Graphics.FONT_XTINY], w * 15 / 100, h * 40 / 100, w * 70 / 100, h * 25 / 100);
    }

    // Which page is showing: a dot each on the right edge.
    private function dots(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var r = w / 120 + 1;
        for (var i = 0; i < PAGES; i++) {
            var y = h / 2 + (2 * i + 1 - PAGES) * r * 2;
            dc.setColor(i == page ? Style.TEXT : Style.DIM, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(w - w * 4 / 100, y, r);
        }
    }
}

class StatsDelegate extends WatchUi.BehaviorDelegate {
    private var _view as StatsView;

    function initialize(view as StatsView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.flip(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.flip(-1);
        return true;
    }

    // START zooms like a tap. A key, not onSelect, so taps reach
    // onTap (connect-iq.md, "On a touch screen onSelect and onBack take taps...").
    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        if (evt.getKey() == WatchUi.KEY_ENTER) {
            _view.zoom();
            return true;
        }
        return false;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        _view.zoom();
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        if (evt.getDirection() == WatchUi.SWIPE_LEFT) {
            _view.flip(1);
            return true;
        }
        return false;
    }

    // MENU (hold UP) or a long press on the screen loads the year again.
    function onHold(evt as WatchUi.ClickEvent) as Boolean {
        return onMenu();
    }

    function onMenu() as Boolean {
        _view.fetch(true);
        return true;
    }
}
