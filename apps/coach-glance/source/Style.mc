import Toybox.Graphics;
import Toybox.Lang;

// Colours and small drawing helpers shared by the glance and the pages. Fitness and fatigue use
// the blue and purple people know from Intervals.icu; form zones follow its chart bands.
(:glance)
module Style {
    const FITNESS = 0x3FA9F5;
    const FATIGUE = 0xD966FF;
    const GREEN = 0x4CD964;
    const AMBER = 0xFFB020;
    const RED = 0xFF4D4D;
    const GREY = 0x8A8F98;
    const DIM = 0x3A3F48;
    const TEXT = 0xFFFFFF;
    const SOFT = 0xC8CCD2;

    // Sports in the week strip, apart from the status colours: run, bike, strength, other.
    const RUN = 0x2EC4B6;
    const BIKE = 0x6FA8DC;
    const STRENGTH = 0xB39DDB;
    const OTHER = 0x9AA0A6;

    function sportColor(s) as Number {
        if ("R".equals(s)) { return RUN; }
        if ("B".equals(s)) { return BIKE; }
        if ("S".equals(s)) { return STRENGTH; }
        return OTHER;
    }

    // Form zones: transition > 20, fresh 5..20, grey -10..5, optimal -30..-10, high risk < -30.
    function formColor(form as Number?) as Number {
        if (form == null) { return GREY; }
        if (form > 20) { return 0xF5C542; }
        if (form > 5) { return FITNESS; }
        if (form >= -10) { return GREY; }
        if (form >= -30) { return GREEN; }
        return RED;
    }

    function formZone(form as Number?) as String {
        if (form == null) { return ""; }
        if (form > 20) { return "transition"; }
        if (form > 5) { return "fresh"; }
        if (form >= -10) { return "grey zone"; }
        if (form >= -30) { return "optimal"; }
        return "high risk";
    }

    function statusColor(s) as Number {
        if ("green".equals(s)) { return GREEN; }
        if ("amber".equals(s)) { return AMBER; }
        if ("red".equals(s)) { return RED; }
        return GREY;
    }

    function statusLabel(s) as String {
        if ("green".equals(s)) { return "GO"; }
        if ("amber".equals(s)) { return "CAUTION"; }
        if ("red".equals(s)) { return "BACK OFF"; }
        return "NOTE";
    }

    function signed(n as Number) as String {
        return n > 0 ? "+" + n : n.toString();
    }

    // Shortens a line with an ellipsis until it fits the width.
    function fit(dc as Graphics.Dc, s as String, font as Graphics.FontType, w as Number) as String {
        if (dc.getTextWidthInPixels(s, font) <= w) {
            return s;
        }
        var n = s.length();
        while (n > 1 && dc.getTextWidthInPixels((s.substring(0, n) as String) + "…", font) > w) {
            n--;
        }
        return (s.substring(0, n) as String) + "…";
    }

    // Lines for one or two series in a box; -1 values are gaps. Both share one scale.
    function lines(dc as Graphics.Dc, x as Number, y as Number, w as Number, h as Number,
            series as Array, colors as Array<Number>, widths as Array<Number>, from as Number) as Void {
        var lo = 9999;
        var hi = -9999;
        for (var s = 0; s < series.size(); s++) {
            var a = series[s] as Array;
            for (var i = from; i < a.size(); i++) {
                var v = a[i] as Number;
                if (v >= 0) {
                    if (v < lo) { lo = v; }
                    if (v > hi) { hi = v; }
                }
            }
        }
        if (hi < lo) {
            return;
        }
        if (hi - lo < 6) {
            hi += 3;
            lo -= 3;
        }
        for (var s = 0; s < series.size(); s++) {
            var a = series[s] as Array;
            var n = a.size() - from;
            if (n < 2) {
                continue;
            }
            dc.setColor(colors[s], Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(widths[s]);
            var px = -1;
            var py = -1;
            for (var i = 0; i < n; i++) {
                var v = a[from + i] as Number;
                if (v < 0) {
                    px = -1;
                    continue;
                }
                var cx = x + i * (w - 1) / (n - 1);
                var cy = y + h - 1 - (v - lo) * (h - 1) / (hi - lo);
                if (px >= 0) {
                    dc.drawLine(px, py, cx, cy);
                }
                px = cx;
                py = cy;
            }
        }
        dc.setPenWidth(1);
    }
}
