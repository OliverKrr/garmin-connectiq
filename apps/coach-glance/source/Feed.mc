import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

// The compact feed the background service writes to Storage and every view reads:
//   "t"   fetched at, epoch seconds          "d"  the local day it was fetched for, YYYY-MM-DD
//   "ctl" "atl" "hrv" "rhr"  one Number per day, oldest first, -1 where Intervals has no value
//   "ramp" ramp rate (Float) or null
//   "n0" "n1"  the coach note of today / tomorrow (Note.parse) or null
//   "w0" "w1"  planned workouts of today / tomorrow (Note.workouts)
// It stays well under the 8 KB a background process may hand over.
(:background, :glance)
module Feed {
    const DAYS = 42;
    const KEY = "feed";
    const STATUS_KEY = "status";

    function load() as Dictionary? {
        var f = Application.Storage.getValue(KEY);
        return f instanceof Dictionary ? f : null;
    }

    function save(f as Dictionary) as Void {
        Application.Storage.setValue(KEY, f as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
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
    function day(offset as Number) as String {
        var m = Time.today().add(new Time.Duration(offset * 86400));
        var g = Gregorian.info(m, Time.FORMAT_SHORT);
        return g.year.format("%04d") + "-" + (g.month as Number).format("%02d") + "-" + g.day.format("%02d");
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
