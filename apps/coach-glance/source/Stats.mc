import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Long-range numbers for the stats screen. They are fetched only when that screen opens, never by
// the background service, which has too little memory for a year: one Intervals.icu /totals
// request that sums every week of the last year on the server, so the watch gets WEEKS small rows.
//   "t" fetched at, epoch seconds      "d" the local day it was fetched on, YYYY-MM-DD
//   "m" Monday of the first week
//   "load" training load per week (sum of the activities' icu_training_load)
//   "ctl" "atl" "hrv" "rhr" weekly means of fitness, fatigue, HRV and resting HR
// Every series has WEEKS Numbers, oldest first, the last being the current week; -1 where
// Intervals has no value (a week without activities has load 0).
module Stats {
    const WEEKS = 53;
    const KEY = "stats";
    const MAX_AGE = 3 * 3600;

    function load() as Dictionary? {
        var s = Application.Storage.getValue(KEY);
        return s instanceof Dictionary ? s : null;
    }

    function save(s as Dictionary) as Void {
        Application.Storage.setValue(KEY, s as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
    }

    // Fetched today and less than MAX_AGE ago.
    function fresh(s as Dictionary?) as Boolean {
        return s != null && Feed.day(0).equals(s["d"]) && s["t"] instanceof Number
            && Time.now().value() - (s["t"] as Number) < MAX_AGE;
    }

    // Days from this week's Monday to today (0 on a Monday).
    function sinceMonday() as Number {
        var dow = Gregorian.info(Time.today(), Time.FORMAT_SHORT).day_of_week as Number;  // 1 = Sunday
        return (dow + 5) % 7;
    }

    // The Mondays of the last WEEKS weeks, oldest first, YYYY-MM-DD.
    function mondays() as Array<String> {
        var back = sinceMonday();
        var out = new [WEEKS] as Array<String>;
        for (var i = 0; i < WEEKS; i++) {
            out[i] = Feed.day(-back - (WEEKS - 1 - i) * 7);
        }
        return out;
    }

    // A /totals response grouped by week, laid out on the given Mondays. Rows only run from the
    // first week with data, so the weeks before it stay -1.
    function compact(data, mondays as Array<String>) as Dictionary {
        var n = mondays.size();
        var at = {} as Dictionary<String, Number>;
        for (var i = 0; i < n; i++) {
            at[mondays[i]] = i;
        }
        var load = gaps(n);
        var ctl = gaps(n);
        var atl = gaps(n);
        var hrv = gaps(n);
        var rhr = gaps(n);
        var rows = data instanceof Dictionary ? data["rows"] : null;
        if (rows instanceof Array) {
            for (var r = 0; r < rows.size(); r++) {
                var row = rows[r];
                if (!(row instanceof Dictionary) || !(row["date"] instanceof String)) {
                    continue;
                }
                var d = row["date"] as String;
                var i = at[d.length() > 10 ? d.substring(0, 10) as String : d];
                if (i == null) {
                    continue;
                }
                load[i] = stat(row["activity"], "icu_training_load", "total", 0);
                ctl[i] = stat(row["wellness"], "ctl", "avg", -1);
                atl[i] = stat(row["wellness"], "atl", "avg", -1);
                hrv[i] = stat(row["wellness"], "hrv", "avg", -1);
                rhr[i] = stat(row["wellness"], "restingHR", "avg", -1);
            }
        }
        return {"m" => mondays[0], "load" => load, "ctl" => ctl, "atl" => atl, "hrv" => hrv, "rhr" => rhr};
    }

    // One number of a /totals Stats object (count, total, avg, stddev), rounded, or dflt.
    function stat(group, field as String, what as String, dflt as Number) as Number {
        if (group instanceof Dictionary) {
            var s = group[field];
            if (s instanceof Dictionary) {
                var v = Feed.whole(s[what]);
                if (v >= 0) {
                    return v;
                }
            }
        }
        return dflt;
    }

    function gaps(n as Number) as Array<Number> {
        var a = new [n] as Array<Number>;
        for (var i = 0; i < n; i++) {
            a[i] = -1;
        }
        return a;
    }

    // The last n entries of a series (all of it when shorter).
    function tail(a, n as Number) as Array<Number> {
        if (!(a instanceof Array)) {
            return [] as Array<Number>;
        }
        return (a.size() <= n ? a : a.slice(a.size() - n, null)) as Array<Number>;
    }

    // [mean, standard deviation] of the present values, as Floats, or null when there are fewer
    // than two.
    function meanSd(a) as Array<Float>? {
        if (!(a instanceof Array)) {
            return null;
        }
        var sum = 0.0;
        var cnt = 0;
        for (var i = 0; i < a.size(); i++) {
            if (a[i] instanceof Number && a[i] >= 0) {
                sum += a[i];
                cnt++;
            }
        }
        if (cnt < 2) {
            return null;
        }
        var m = sum / cnt;
        var sq = 0.0;
        for (var i = 0; i < a.size(); i++) {
            if (a[i] instanceof Number && a[i] >= 0) {
                sq += (a[i] - m) * (a[i] - m);
            }
        }
        return [m, Math.sqrt(sq / cnt).toFloat()] as Array<Float>;
    }

    // Per day, the mean of the present values among it and the k - 1 days before; -1 when none.
    function rolling(a, k as Number) as Array<Number> {
        var n = a instanceof Array ? a.size() : 0;
        var out = new [n] as Array<Number>;
        for (var i = 0; i < n; i++) {
            var sum = 0;
            var cnt = 0;
            for (var j = i; j >= 0 && j > i - k; j--) {
                var v = (a as Array)[j];
                if (v instanceof Number && v >= 0) {
                    sum += v;
                    cnt++;
                }
            }
            out[i] = cnt == 0 ? -1 : (sum.toFloat() / cnt + 0.5).toNumber();
        }
        return out;
    }

    // Mean load of the `weeks` complete weeks before the current one (the last entry), or null.
    function avgLoad(load, weeks as Number) as Number? {
        if (!(load instanceof Array) || load.size() < 2) {
            return null;
        }
        var sum = 0;
        var cnt = 0;
        for (var i = load.size() - 2; i >= 0 && i >= load.size() - 1 - weeks; i--) {
            if (load[i] >= 0) {
                sum += load[i];
                cnt++;
            }
        }
        return cnt == 0 ? null : (sum.toFloat() / cnt + 0.5).toNumber();
    }

    // The planned training load of the rest of this week from tomorrow on, from the feed's
    // workouts (today's plan may already be done, and its load is then in this week's total).
    function plannedRest(f as Dictionary?) as Number {
        if (f == null) {
            return 0;
        }
        var age = Feed.age(f);
        var sum = 0;
        for (var i = 1; i <= 6 - sinceMonday(); i++) {
            sum += ((Feed.dayAt(f, i, age)[2] as Array)[1] as Number);
        }
        return sum;
    }

    // API key "demo": a made-up year.
    function demo() as Dictionary {
        var load = new [WEEKS] as Array<Number>;
        var ctl = new [WEEKS] as Array<Number>;
        var atl = new [WEEKS] as Array<Number>;
        var hrv = new [WEEKS] as Array<Number>;
        var rhr = new [WEEKS] as Array<Number>;
        for (var i = 0; i < WEEKS; i++) {
            load[i] = (260 + 40 * Math.sin(i * 0.9) + i * 2 - (i % 4 == 3 ? 90 : 0)).toNumber();
            ctl[i] = (34 + i * 0.35 + 4 * Math.sin(i * 0.3)).toNumber();
            atl[i] = (ctl[i] + 4 + 9 * Math.sin(i * 0.9) - (i % 4 == 3 ? 12 : 0)).toNumber();
            hrv[i] = (53 + 3 * Math.sin(i * 0.4)).toNumber();
            rhr[i] = (45 - i / 26 + Math.sin(i * 0.5)).toNumber();
        }
        load[WEEKS - 1] = 120;
        var ms = mondays();
        return {"t" => Time.now().value(), "d" => Feed.day(0), "m" => ms[0],
            "load" => load, "ctl" => ctl, "atl" => atl, "hrv" => hrv, "rhr" => rhr};
    }
}

// The stats screen's one request, run in the app (not the background) when the screen opens.
class StatsFetch {
    private var _done as Method(ok as Boolean, msg as String) as Void;
    private var _mondays as Array<String>;

    function initialize(done as Method(ok as Boolean, msg as String) as Void) {
        _done = done;
        _mondays = Stats.mondays();
    }

    function start() as Void {
        if ("demo".equals(Application.Properties.getValue("apiKey"))) {
            Stats.save(Stats.demo());
            _done.invoke(true, "ok");
            return;
        }
        var opts = Fetcher.options();
        if (opts == null) {
            _done.invoke(false, "no API key");
            return;
        }
        Communications.makeWebRequest(Fetcher.url("/totals"), {
            "oldest" => _mondays[0],
            "newest" => Feed.day(0),
            "groupBy" => "week",
            "activityFields" => "icu_training_load",
            "wellnessFields" => "ctl,atl,hrv,restingHR"
        }, opts, method(:onTotals));
    }

    function onTotals(code as Number, data as Dictionary or String or Null) as Void {
        if (code != 200 || !(data instanceof Dictionary)) {
            _done.invoke(false, Fetcher.explain("stats", code));
            return;
        }
        var s = Stats.compact(data, _mondays);
        s["t"] = Time.now().value();
        s["d"] = Feed.day(0);
        Stats.save(s);
        _done.invoke(true, "ok");
    }
}
