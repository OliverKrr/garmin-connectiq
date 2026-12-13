import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

// The app's pages, stepped with UP/DOWN or a swipe: Today (status, headline, body), Range
// (floor / plan / ceiling), Tomorrow (only when a note for tomorrow exists) and Load (6-week
// fitness, fatigue and form, ramp, HRV, resting HR).
class CoachView extends WatchUi.View {
    enum { TODAY, RANGE, TOMORROW, LOAD }

    var page as Number = 0;
    var syncing as Boolean = false;
    // The note on screen did not fit: the footer offers the reader.
    private var _cut as Boolean = false;
    private var _fetcher as Fetcher?;

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        var f = Feed.load();
        var stale = f == null || !Feed.day(0).equals(f["d"]) || Time.now().value() - (f["t"] as Number) > 600;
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
        if (ok) {
            Publish.after(false);  // the user is looking already: record, don't buzz
        }
        WatchUi.requestUpdate();
    }

    // Pages present right now, in order.
    function pages() as Array<Number> {
        var f = Feed.load();
        if (f != null && (f["n1"] != null || (f["w1"] instanceof Array && (f["w1"] as Array).size() > 0))) {
            return [TODAY, RANGE, TOMORROW, LOAD];
        }
        return [TODAY, RANGE, LOAD];
    }

    function step(by as Number) as Void {
        var n = pages().size();
        page = (page + by + n) % n;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Style.TEXT, Graphics.COLOR_BLACK);
        dc.clear();
        var f = Feed.load();
        var ps = pages();
        if (page >= ps.size()) {
            page = 0;
        }
        _cut = false;
        if (f == null) {
            empty(dc);
        } else if (ps[page] == TODAY) {
            _cut = Pages.note(dc, f, "TODAY", f["n0"] as Dictionary?, f["w0"]);
        } else if (ps[page] == RANGE) {
            Pages.range(dc, f["n0"] as Dictionary?, f["w0"]);
        } else if (ps[page] == TOMORROW) {
            _cut = Pages.note(dc, f, "TOMORROW", f["n1"] as Dictionary?, f["w1"]);
        } else {
            Pages.load(dc, f);
        }
        if (f != null) {
            Pages.dots(dc, page, ps.size());
        }
        footer(dc, f);
    }

    // The note of the page on screen (Today, Range or Tomorrow) with its label, or null.
    function noteOnScreen() as Array? {
        var f = Feed.load();
        if (f == null) {
            return null;
        }
        var p = pages()[page];
        var key = p == TOMORROW ? "n1" : "n0";
        if (p == LOAD || !(f[key] instanceof Dictionary)) {
            return null;
        }
        return [p == TOMORROW ? "TOMORROW" : "TODAY", f[key]];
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
    private function footer(dc as Graphics.Dc, f as Dictionary?) as Void {
        if (f == null) {
            return;
        }
        var text;
        var st = Feed.status();
        if (syncing) {
            text = "syncing…";
        } else if (_cut) {
            text = "START: read all";
        } else if (st != null && !st.equals("ok")) {
            text = st;
        } else {
            var mins = (Time.now().value() - (f["t"] as Number)) / 60;
            text = mins < 1 ? "just now" : (mins < 60 ? mins + " min ago" : (mins / 60) + " h ago");
        }
        dc.setColor(Style.GREY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 93 / 100, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
