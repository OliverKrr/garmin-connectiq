import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

// The compact feed the fetch writes to Storage and the app's views read:
//   "v"   format version (VERSION); an older feed counts as missing
//   "t"   notes fetched at, epoch seconds    "tw" everything fetched at (Due.FULL)
//   "d"  the local day it was fetched for, YYYY-MM-DD
//   "ctl" "atl" "hrv" "rhr"  one Number per day, oldest first, -1 where Intervals has no value
//   "ramp" ramp rate (Float) or null
//   "n"   WEEK coach notes, today first (Note.parse or null)
//   "w"   WEEK lists of planned workouts, today first (Note.workouts)
//   "x"   WEEK [sport, load] pairs of those workouts, today first (Note.kind)
// The glance never reads it: it reads the few values in Summary (key "g").
(:background)
module Feed {
    const DAYS = 42;
    const WEEK = 7;
    const VERSION = 3;
    const KEY = "feed";
    const STATUS_KEY = "status";

    const TIME_KEY = "ft";

    // The feed read last, so a redraw after a swipe or tap reads one small number from Storage
    // instead of the whole feed. Valid while TIME_KEY still holds its fetch time, which every
    // save() rewrites, also the background's. Treat it as read-only.
    var _cache as Dictionary? = null;

    function load() as Dictionary? {
        var t = Application.Storage.getValue(TIME_KEY);
        if (_cache != null && t != null && t == _cache["t"]) {
            return _cache;
        }
        var f = Application.Storage.getValue(KEY);
        _cache = f instanceof Dictionary && f["v"] == VERSION ? f : null;
        return _cache;
    }

    function save(f as Dictionary) as Void {
        f["v"] = VERSION;
        Application.Storage.setValue(KEY, f as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
        Application.Storage.setValue(TIME_KEY, f["t"] as Application.PropertyValueType);
        _cache = f;
        Summary.save(f);
    }

    // How many days old the feed is (0 = fetched today), or -1 when older than a week.
    function age(f as Dictionary) as Number {
        for (var k = 0; k < WEEK; k++) {
            if (day(-k).equals(f["d"])) {
                return k;
            }
        }
        return -1;
    }

    // The note, workouts and [sport, load] of today + offset, as [note or null, workouts, kind],
    // from a feed that may be a day or two old.
    function dayOf(f as Dictionary, offset as Number) as Array {
        return dayAt(f, offset, age(f));
    }

    // dayOf with the feed's age k already known, for a caller that reads several days at once:
    // age() formats up to a week of dates, too much to repeat for every day of every redraw.
    function dayAt(f as Dictionary, offset as Number, k as Number) as Array {
        var i = offset + k;
        var ns = f["n"];
        var ws = f["w"];
        var xs = f["x"];
        if (k < 0 || i < 0 || !(ns instanceof Array) || i >= ns.size()) {
            return [null, [], ["", 0]];
        }
        var wo = ws instanceof Array && i < ws.size() ? ws[i] : [];
        var x = xs instanceof Array && i < xs.size() && xs[i] instanceof Array ? xs[i] : ["", 0];
        return [ns[i], wo, x];
    }

    // The last fetch's outcome for the views: "ok" or a short error.
    function status() as String? {
        var s = Application.Storage.getValue(STATUS_KEY);
        return s instanceof String ? s : null;
    }

    function setStatus(s as String) as Void {
        Application.Storage.setValue(STATUS_KEY, s);
    }

    // Wellness records (Intervals objects with "id" = YYYY-MM-DD) laid out on the given days.
    function compactWellness(recs as Array, days as Array<String>) as Dictionary {
        var byDay = {} as Dictionary;
        for (var i = 0; i < recs.size(); i++) {
            var r = recs[i];
            if (r instanceof Dictionary && r["id"] instanceof String) {
                byDay[r["id"]] = r;
            }
        }
        var ctl = new [days.size()] as Array<Number>;
        var atl = new [days.size()] as Array<Number>;
        var hrv = new [days.size()] as Array<Number>;
        var rhr = new [days.size()] as Array<Number>;
        var ramp = null;
        for (var i = 0; i < days.size(); i++) {
            var r = byDay[days[i]];
            var d = (r instanceof Dictionary ? r : {}) as Dictionary<String, Object?>;
            ctl[i] = whole(d["ctl"]);
            atl[i] = whole(d["atl"]);
            hrv[i] = whole(d["hrv"]);
            rhr[i] = whole(d["restingHR"]);
            var rr = d["rampRate"] as Object?;
            if (rr instanceof Number || rr instanceof Float || rr instanceof Double) {
                ramp = rr.toFloat();
            }
        }
        return {"ctl" => ctl, "atl" => atl, "hrv" => hrv, "rhr" => rhr, "ramp" => ramp};
    }

    // Rounded half away from zero; -1 for a missing value.
    function whole(v) as Number {
        if (v instanceof Number) {
            return v;
        }
        if (v instanceof Float || v instanceof Double) {
            var f = v.toFloat();
            return (f >= 0 ? f + 0.5 : f - 0.5).toNumber();
        }
        return -1;
    }

    // The newest value of a series that is not missing, or null.
    function last(a) as Number? {
        if (!(a instanceof Array)) {
            return null;
        }
        for (var i = a.size() - 1; i >= 0; i--) {
            if (a[i] instanceof Number && a[i] >= 0) {
                return a[i];
            }
        }
        return null;
    }

    // Form = fitness - fatigue on the newest day that has both.
    function form(f as Dictionary?) as Number? {
        if (f == null || !(f["ctl"] instanceof Array) || !(f["atl"] instanceof Array)) {
            return null;
        }
        var c = f["ctl"] as Array;
        var a = f["atl"] as Array;
        for (var i = c.size() - 1; i >= 0; i--) {
            if (c[i] >= 0 && a[i] >= 0) {
                return (c[i] as Number) - (a[i] as Number);
            }
        }
        return null;
    }

    // Mean of the last n present values (n days back from the newest), or null.
    function mean(a, n as Number) as Number? {
        if (!(a instanceof Array)) {
            return null;
        }
        var sum = 0;
        var cnt = 0;
        for (var i = a.size() - 1; i >= 0 && i >= a.size() - n; i--) {
            if (a[i] instanceof Number && a[i] >= 0) {
                sum += a[i];
                cnt++;
            }
        }
        return cnt == 0 ? null : (sum.toFloat() / cnt + 0.5).toNumber();
    }

    // YYYY-MM-DD of today plus offset days, in the watch's local time.
    // Counted from noon: from midnight, a clock change in between could land on the day before.
    function day(offset as Number) as String {
        var m = Time.today().add(new Time.Duration(offset * 86400 + 43200));
        var g = Gregorian.info(m, Time.FORMAT_SHORT);
        return g.year.format("%04d") + "-" + (g.month as Number).format("%02d") + "-" + g.day.format("%02d");
    }

    // WEEK days from today on.
    function week() as Array<String> {
        var out = new [WEEK] as Array<String>;
        for (var i = 0; i < WEEK; i++) {
            out[i] = day(i);
        }
        return out;
    }

    // The last DAYS days, oldest first, ending today.
    function days() as Array<String> {
        var out = new [DAYS] as Array<String>;
        for (var i = 0; i < DAYS; i++) {
            out[i] = day(i - DAYS + 1);
        }
        return out;
    }
}

// The few values the glance draws, kept apart from the feed so the glance loads neither the feed
// nor the code that parses it: it starts faster in the widget loop.
//   "f" form or null   "c" "a" fitness and fatigue of the last 14 days
//   "s0" "s1" status of today / tomorrow   "l0" "l1" their one-line summary
(:background)
module Summary {
    const KEY = "g";

    function save(f as Dictionary) as Void {
        Application.Storage.setValue(KEY, build(f) as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
    }

    function build(f as Dictionary) as Dictionary {
        var g = {"f" => Feed.form(f), "c" => tail(f["ctl"], 14), "a" => tail(f["atl"], 14)} as Dictionary;
        for (var i = 0; i < 2; i++) {
            var d = Feed.dayOf(f, i);
            var n = d[0] as Dictionary?;
            var line = n != null ? Note.str(n["h"]) : "";
            if (line.length() == 0) {
                var wo = d[1] as Array;
                line = wo.size() > 0 ? wo[0] as String : (i == 0 ? "no note today" : "");
            }
            g["s" + i] = n != null ? n["s"] : null;
            g["l" + i] = line;
        }
        return g;
    }

    function tail(a, n as Number) as Array {
        if (!(a instanceof Array)) {
            return [];
        }
        return a.size() <= n ? a : a.slice(a.size() - n, null);
    }
}
