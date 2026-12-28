import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;

// Runs Due over one day in 30-minute steps from midnight (times in seconds of that day) and counts
// the requests. noteAt and hrvAt = when today's note and HRV appear, acts = when activities end.
function dueDay(noteAt as Number, hrvAt as Number, acts as Array<Number>, logger as Test.Logger) as Number {
    var f = null as Dictionary?;
    var n = 0;
    var line = "";
    for (var now = 0; now < 86400; now += 1800) {
        var act = 0;
        for (var i = 0; i < acts.size(); i++) {
            if (acts[i] <= now) { act = acts[i]; }
        }
        // 1 s late now and then, as on a watch.
        var at = now + (now / 1800) % 3;
        var what = Due.background(f, at, now / 3600, act, 1800);
        if (what == Due.NONE) { continue; }
        n += what == Due.FULL ? 3 : 1;
        line += (what == Due.FULL ? " F" : " n") + (now / 3600) + (now % 3600 == 0 ? "" : "½");
        if (f == null) { f = {"d" => Feed.day(0)}; }
        f["t"] = at;
        f["n"] = [now >= noteAt ? {"h" => "x"} : null];
        if (what == Due.FULL) {
            f["tw"] = at;
            f["hrv"] = [50, now >= hrvAt ? 50 : -1];
        }
    }
    logger.debug(n + ":" + line);
    return n;
}

(:test)
function due_aDayStaysFarBelowTheLimit(logger as Test.Logger) as Boolean {
    var h = 3600;
    var usual = dueDay(6 * h, 7 * h, [18 * h], logger);
    var busy = dueDay(10 * h, 9 * h, [8 * h, 12 * h + 900, 18 * h], logger);
    var never = dueDay(99 * h, 99 * h, [] as Array<Number>, logger);
    return usual <= 30 && busy <= 40 && never <= 40;
}

(:test)
function due_nightAndFreshFeedAskNothing(logger as Test.Logger) as Boolean {
    var f = {"d" => Feed.day(0), "t" => 100000, "tw" => 100000, "n" => [null], "hrv" => [50, 50]};
    return Due.background(null, 100000, 2, 0, 1800) == Due.NONE
        && Due.background(null, 100000, 23, 0, 1800) == Due.NONE
        && Due.background(f, 101000, 8, 0, 1800) == Due.NONE
        && Due.background(f, 101800, 8, 0, 1800) == Due.NOTES
        // After 11:00 a missing note is looked for every two hours, or as rarely as the setting says.
        && Due.background(f, 101800, 13, 0, 1800) == Due.NONE
        && Due.background(f, 107200, 13, 0, 1800) == Due.NOTES
        && Due.background(f, 107200, 13, 0, 14400) == Due.NONE;
}

(:test)
function due_activityWaitsForItsUpload(logger as Test.Logger) as Boolean {
    var f = {"d" => Feed.day(0), "t" => 100000, "tw" => 100000, "n" => [{"h" => "x"}], "hrv" => [50, 50]};
    var early = Due.background(f, 100600, 13, 100500, 1800);
    var later = Due.background(f, 100900, 13, 100500, 1800);
    f["t"] = 100900;
    f["tw"] = 100900;
    return early == Due.NONE && later == Due.FULL && Due.background(f, 101000, 13, 100500, 1800) == Due.NONE;
}

(:test)
function due_openingTheApp(logger as Test.Logger) as Boolean {
    var f = {"d" => Feed.day(0), "t" => 100000, "tw" => 100000, "n" => [null], "hrv" => [50, 50]};
    var old = {"d" => Feed.day(-1), "t" => 100000, "tw" => 100000};
    var before = {"d" => Feed.day(0), "t" => 100000};  // stored by a version without "tw"
    return Due.open(f, 100300, 2, 0) == Due.NONE && Due.open(f, 100700, 2, 0) == Due.NOTES
        && Due.open(f, 103600, 2, 0) == Due.FULL && Due.open(null, 100300, 2, 0) == Due.FULL
        && Due.open(old, 100300, 2, 0) == Due.FULL && Due.open(before, 100300, 2, 0) == Due.FULL;
}

(:test)
function due_refusalWaits(logger as Test.Logger) as Boolean {
    var now = Time.now().value();
    Refusal.note(500);
    var none = Refusal.waiting(now);
    Refusal.note(401);
    var key = Refusal.waiting(now);
    Refusal.keyChanged();
    var newKey = Refusal.waiting(now);
    Refusal.note(429);
    Refusal.keyChanged();
    var limit = Refusal.waiting(now);
    var over = Refusal.waiting(now + 3700);
    Application.Storage.deleteValue(Refusal.KEY);
    logger.debug([none, key, newKey, limit, over].toString());
    return none == 0 && key == 401 && newKey == 0 && limit == 429 && over == 0;
}

(:test)
class FetchResult {
    var ok as Boolean? = null;
    function done(good as Boolean, msg as String) as Void { ok = good; }
}

// A notes-only answer replaces the notes and leaves the rest of the stored feed, "tw" included.
(:test)
function fetcher_notesOnlyKeepsTheRest(logger as Test.Logger) as Boolean {
    var t = Time.now().value() - 5000;
    Feed.save({"t" => t, "tw" => t, "d" => Feed.day(0), "ctl" => [50, 51], "atl" => [40, 41], "hrv" => [50, 50],
        "rhr" => [45, 45], "ramp" => null, "n" => [null], "w" => [["Run"]], "x" => [["R", 40]]});
    var r = new FetchResult();
    new Fetcher(r.method(:done)).onNotes(200, [{"category" => "NOTE", "name" => "New", "description" => "status: green",
        "start_date_local" => Feed.day(0) + "T00:00:00"}] as Object as Dictionary);
    var f = Feed.load() as Dictionary;
    var g = Application.Storage.getValue(Summary.KEY) as Dictionary;
    Application.Storage.deleteValue(Feed.KEY);
    Application.Storage.deleteValue(Feed.TIME_KEY);
    Application.Storage.deleteValue(Summary.KEY);
    Application.Storage.deleteValue(Feed.STATUS_KEY);
    logger.debug(f.toString());
    return r.ok == true && "New".equals(((f["n"] as Array)[0] as Dictionary)["h"]) && f["tw"] == t
        && (f["t"] as Number) > t && (f["ctl"] as Array).size() == 2 && "New".equals(g["l0"]);
}
