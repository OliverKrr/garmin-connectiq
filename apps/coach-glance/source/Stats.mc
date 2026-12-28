import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Long-range numbers for the stats screen. They are fetched only when that screen opens, never by
// the background service, which has too little memory for a year: one Intervals.icu /totals
// request that sums every week of the last year on the server, so the watch gets WEEKS small rows,
// and the year's activities (date, sport and time only) in CHUNK-week pieces for the volume per
// sport. The whole year of activities is read once a week; in between only the last RECENT weeks
// are read again and the older ones kept. /totals can filter by sport too, but it answers for the athlete's sport groups, and
// strength usually sits in "Other" together with walks and skiing.
//   "t" fetched at, epoch seconds      "d" the local day it was fetched on, YYYY-MM-DD
//   "m" Monday of the first week        "tv" the whole year's volume fetched at, epoch seconds
//   "load" training load per week (sum of the activities' icu_training_load)
//   "ctl" "atl" "hrv" "rhr" weekly means of fitness, fatigue, HRV and resting HR
//   "v" minutes per week and sport, keyed like Note.sportOf: "R" run, "B" bike, "S" strength,
//       "O" other (0 where there was none)
// Every series has WEEKS Numbers, oldest first, the last being the current week; -1 where
// Intervals has no value (a week without activities has load 0).
module Stats {
    const WEEKS = 53;
    const CHUNK = 14;
    const SPORTS = ["R", "B", "S", "O"];
    const KEY = "stats";
    const MAX_AGE = 3 * 3600;
    const RECENT = 5;
    const VOLUME_AGE = 7 * 86400;

    function load() as Dictionary? {
        var s = Application.Storage.getValue(KEY);
        return s instanceof Dictionary ? s : null;
    }

    function save(s as Dictionary) as Void {
        Application.Storage.setValue(KEY, s as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
    }

    // Complete, fetched today and less than MAX_AGE ago.
    function fresh(s as Dictionary?) as Boolean {
        return s != null && s["v"] instanceof Dictionary && Feed.day(0).equals(s["d"]) && s["t"] instanceof Number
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

    // Zeroes per sport, to be filled by addVolume.
    function noVolume(n as Number) as Dictionary {
        var v = {};
        for (var k = 0; k < SPORTS.size(); k++) {
            var a = new [n] as Array<Number>;
            for (var i = 0; i < n; i++) {
                a[i] = 0;
            }
            v[SPORTS[k]] = a;
        }
        return v;
    }

    // The volume per week of an older copy, in seconds, moved to weeks starting at Monday `first`, with the
    // last RECENT weeks set to 0 for a new count. Null when the copy cannot serve: no volume, or
    // its weeks lie more than RECENT - 1 behind.
    function keptVolume(s as Dictionary?, first as String) as Dictionary? {
        if (s == null || !(s["v"] instanceof Dictionary) || !(s["m"] instanceof String)) {
            return null;
        }
        var shift = 0;
        while (!weeksBefore(first, shift).equals(s["m"])) {
            shift++;
            if (shift >= RECENT) {
                return null;
            }
        }
        var old = s["v"] as Dictionary;
        var v = noVolume(WEEKS);
        for (var k = 0; k < SPORTS.size(); k++) {
            var a = v[SPORTS[k]] as Array<Number>;
            var b = old[SPORTS[k]];
            if (!(b instanceof Array) || b.size() != WEEKS) {
                return null;
            }
            for (var i = 0; i < WEEKS - RECENT; i++) {
                a[i] = (b[i + shift] as Number) * 60;
            }
        }
        return v;
    }

    // The date n weeks before a YYYY-MM-DD, counted from noon like Feed.day.
    function weeksBefore(date as String, n as Number) as String {
        if (n == 0) {
            return date;
        }
        var at = Gregorian.moment({:year => (date.substring(0, 4) as String).toNumber() as Number,
            :month => (date.substring(5, 7) as String).toNumber() as Number,
            :day => (date.substring(8, 10) as String).toNumber() as Number, :hour => 12});
        var g = Gregorian.utcInfo(at.subtract(new Time.Duration(n * 7 * 86400)) as Time.Moment, Time.FORMAT_SHORT);
        return g.year.format("%04d") + "-" + (g.month as Number).format("%02d") + "-" + g.day.format("%02d");
    }

    // Adds the seconds of the activities that fall in the weeks from..to-1 to v. The moving time
    // counts, or the elapsed time where there is none.
    function addVolume(v as Dictionary, activities as Array, mondays as Array<String>, from as Number, to as Number) as Void {
        var starts = new [mondays.size()] as Array<Number>;
        for (var i = 0; i < starts.size(); i++) {
            starts[i] = dayNumber(mondays[i]);
        }
        for (var r = 0; r < activities.size(); r++) {
            var act = activities[r];
            if (!(act instanceof Dictionary) || !(act["start_date_local"] instanceof String)) {
                continue;
            }
            var d = dayNumber(act["start_date_local"] as String);
            var i = starts.size() - 1;
            while (i >= 0 && starts[i] > d) {
                i--;
            }
            if (i < from || i >= to) {
                continue;
            }
            var secs = Feed.whole(act["moving_time"]);
            if (secs <= 0) {
                secs = Feed.whole(act["elapsed_time"]);
            }
            if (secs > 0) {
                var a = v[Note.sportOf(act["type"])] as Array<Number>;
                a[i] = a[i] + secs;
            }
        }
    }

    // "2026-12-28..." as 20261228, to compare dates; 0 when it is none.
    function dayNumber(s as String) as Number {
        if (s.length() < 10) {
            return 0;
        }
        var y = (s.substring(0, 4) as String).toNumber();
        var m = (s.substring(5, 7) as String).toNumber();
        var d = (s.substring(8, 10) as String).toNumber();
        return y == null || m == null || d == null ? 0 : y * 10000 + m * 100 + d;
    }

    // Seconds to whole minutes, in place.
    function toMinutes(v as Dictionary) as Void {
        for (var k = 0; k < SPORTS.size(); k++) {
            var a = v[SPORTS[k]] as Array<Number>;
            for (var i = 0; i < a.size(); i++) {
                a[i] = (a[i] + 30) / 60;
            }
        }
    }

    // Minutes per week over all sports.
    function volume(v as Dictionary) as Array<Number> {
        var n = (v["R"] as Array).size();
        var out = new [n] as Array<Number>;
        for (var i = 0; i < n; i++) {
            out[i] = 0;
            for (var k = 0; k < SPORTS.size(); k++) {
                out[i] = out[i] + (v[SPORTS[k]] as Array<Number>)[i];
            }
        }
        return out;
    }

    // Per sport, the mean minutes per week of the last n weeks without the running one. Weeks
    // before the first activity of the year do not count, so a new account is not averaged down.
    function avgVolume(v as Dictionary, n as Number) as Array<Number> {
        var all = volume(v);
        var end = all.size() - 1;
        var from = all.size() - n;
        if (from < 0) { from = 0; }
        var start = 0;
        while (start < end && all[start] == 0) {
            start++;
        }
        if (start > from) { from = start; }
        var out = new [SPORTS.size()] as Array<Number>;
        for (var k = 0; k < SPORTS.size(); k++) {
            var a = v[SPORTS[k]] as Array<Number>;
            var sum = 0;
            for (var i = from; i < end; i++) {
                sum += a[i];
            }
            out[k] = end > from ? (sum + (end - from) / 2) / (end - from) : 0;
        }
        return out;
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
        var v = noVolume(WEEKS);
        var run = v["R"] as Array<Number>;
        var bike = v["B"] as Array<Number>;
        var gym = v["S"] as Array<Number>;
        var other = v["O"] as Array<Number>;
        for (var i = 0; i < WEEKS; i++) {
            var easy = i % 4 == 3 ? 60 : 100;
            run[i] = ((150 + i + 40 * Math.sin(i * 0.9)) * easy / 100).toNumber();
            bike[i] = ((90 + 60 * Math.sin(i * 0.25)) * easy / 100).toNumber();
            gym[i] = i % 5 == 0 ? 40 : 80;
            other[i] = i % 6 == 2 ? 120 : 0;
        }
        run[WEEKS - 1] = 65;
        bike[WEEKS - 1] = 0;
        gym[WEEKS - 1] = 40;
        var ms = mondays();
        return {"t" => Time.now().value(), "d" => Feed.day(0), "m" => ms[0],
            "load" => load, "ctl" => ctl, "atl" => atl, "hrv" => hrv, "rhr" => rhr, "v" => v};
    }
}

// The stats screen's requests, one after the other, run in the app (not the background).
class StatsFetch {
    private var _done as Method(ok as Boolean, msg as String) as Void;
    private var _mondays as Array<String>;
    private var _stats as Dictionary = {};
    private var _volume as Dictionary = {};
    private var _from as Number = 0;  // first week of the activities being loaded
    private var _all as Boolean = false;
    private var _volumeAt as Number = 0;

    function initialize(done as Method(ok as Boolean, msg as String) as Void) {
        _done = done;
        _mondays = Stats.mondays();
    }

    // all = read the whole year of activities, also when a recent copy could serve.
    function start(all as Boolean) as Void {
        _all = all;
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
        if (Refusal.waiting(Time.now().value()) == 429) {
            _done.invoke(false, Fetcher.LIMITED);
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
            _done.invoke(false, Fetcher.failed("stats", code));
            return;
        }
        _stats = Stats.compact(data, _mondays);
        var old = Stats.load();
        var at = old != null ? old["tv"] : null;
        var kept = !_all && at instanceof Number && Time.now().value() - at < Stats.VOLUME_AGE
            ? Stats.keptVolume(old, _mondays[0]) : null;
        if (kept != null) {
            _volume = kept;
            _volumeAt = at as Number;
            _from = Stats.WEEKS - Stats.RECENT;
        } else {
            _volume = Stats.noVolume(Stats.WEEKS);
            _volumeAt = Time.now().value();
        }
        activities();
    }

    // The activities of CHUNK weeks from _from on.
    private function activities() as Void {
        var opts = Fetcher.options();
        if (opts == null) {
            _done.invoke(false, "no API key");
            return;
        }
        Communications.makeWebRequest(Fetcher.url("/activities"), {
            "oldest" => _mondays[_from],
            "newest" => (to() < Stats.WEEKS ? _mondays[to()] : Feed.day(1)) + "T00:00:00",
            "fields" => "start_date_local,type,moving_time,elapsed_time"
        }, opts, method(:onActivities));
    }

    private function to() as Number {
        return _from + Stats.CHUNK < Stats.WEEKS ? _from + Stats.CHUNK : Stats.WEEKS;
    }

    function onActivities(code as Number, data as Dictionary or String or Null) as Void {
        var list = data as Object;
        if (code != 200 || !(list instanceof Array)) {
            // The rest of the stats is good: show it with the volume from before, and leave the
            // copy marked old, so the next look tries again.
            var old = Stats.load();
            if (old != null && old["v"] instanceof Dictionary && (_stats["m"] as String).equals(old["m"])) {
                _stats["v"] = old["v"];
                _stats["tv"] = old["tv"];
            }
            store(0);
            _done.invoke(false, Fetcher.failed("activities", code));
            return;
        }
        Stats.addVolume(_volume, list, _mondays, _from, to());
        _from = to();
        if (_from < Stats.WEEKS) {
            activities();
            return;
        }
        Stats.toMinutes(_volume);
        _stats["v"] = _volume;
        _stats["tv"] = _volumeAt;
        store(Time.now().value());
        _done.invoke(true, "ok");
    }

    private function store(at as Number) as Void {
        _stats["t"] = at;
        _stats["d"] = Feed.day(0);
        Stats.save(_stats);
    }
}
