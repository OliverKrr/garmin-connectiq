import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

(:test)
function note_parsesKeysAndBody(logger as Test.Logger) as Boolean {
    var n = Note.parse("Tempo, aber mit Bremse", "status: Amber\nHRV leicht tief.\n  RHR normal.\nFloor: 30' locker\nplan: 5x1 km @ 4:05\nceiling: +2 Wdh., nur wenn RHR < 46\n");
    logger.debug(n.toString());
    return "Tempo, aber mit Bremse".equals(n["h"]) && "amber".equals(n["s"])
        && "HRV leicht tief. RHR normal.".equals(n["b"]) && "30' locker".equals(n["f"])
        && "5x1 km @ 4:05".equals(n["p"]) && "+2 Wdh., nur wenn RHR < 46".equals(n["c"]);
}

(:test)
function note_withoutKeysIsAllBody(logger as Test.Logger) as Boolean {
    var n = Note.parse("Ruhetag", "Heute nichts. Ziel: ausschlafen.\r\nMorgen Q2.");
    // "Ziel:" sits mid-line and "Heute nichts. Ziel" is no key, so it stays body text.
    return n["s"] == null && n["p"] == null && "Heute nichts. Ziel: ausschlafen. Morgen Q2.".equals(n["b"]);
}

(:test)
function note_germanStatusWordsWork(logger as Test.Logger) as Boolean {
    return "green".equals(Note.normStatus("grün")) && "red".equals(Note.normStatus("Rot – Pause"))
        && Note.normStatus("blau") == null;
}

(:test)
function note_pickPrefersCoachNoteThenKeyedThenFirst(logger as Test.Logger) as Boolean {
    var d = "2026-12-13";
    var plain = {"category" => "NOTE", "name" => "Plain", "start_date_local" => d + "T00:00:00"};
    var keyed = {"category" => "NOTE", "name" => "Keyed", "description" => "plan: 10k", "start_date_local" => d + "T00:00:00"};
    var coach = {"category" => "NOTE", "name" => "Coach", "external_id" => "coach-watch-" + d, "start_date_local" => d + "T00:00:00"};
    var other = {"category" => "NOTE", "name" => "Other day", "external_id" => "coach-watch-2026-12-14", "start_date_local" => "2026-12-14T00:00:00"};
    var wo = {"category" => "WORKOUT", "name" => "5x1k", "moving_time" => 3300, "start_date_local" => d + "T07:00:00"};
    var a = Note.pick([plain, keyed, coach, other, wo], d) as Dictionary;
    var b = Note.pick([plain, keyed, other], d) as Dictionary;
    var c = Note.pick([plain, other], d) as Dictionary;
    var none = Note.pick([other, wo], d);
    var ws = Note.workouts([plain, wo, other], d);
    logger.debug(ws.toString());
    return "Coach".equals(a["h"]) && "Keyed".equals(b["h"]) && "Plain".equals(c["h"]) && none == null
        && ws.size() == 1 && "5x1k · 55'".equals(ws[0]);
}

(:test)
function note_clipsLongText(logger as Test.Logger) as Boolean {
    var long = "";
    for (var i = 0; i < 60; i++) { long += "abcdefghij"; }
    var n = Note.parse(long, long);
    return (n["h"] as String).length() == 80 && (n["b"] as String).length() == Note.MAX_BODY;
}

(:test)
function feed_compactsWellnessOnDays(logger as Test.Logger) as Boolean {
    var days = ["2026-12-11", "2026-12-12", "2026-12-13"];
    var recs = [
        {"id" => "2026-12-11", "ctl" => 60.4, "atl" => 70.6, "hrv" => 55, "restingHR" => 44, "rampRate" => 3.25},
        {"id" => "2026-12-13", "ctl" => 61.5, "atl" => 66.0, "hrv" => 51.0}
    ];
    var f = Feed.compactWellness(recs, days);
    logger.debug(f.toString());
    var ctl = f["ctl"] as Array;
    var atl = f["atl"] as Array;
    return ctl[0] == 60 && ctl[1] == -1 && ctl[2] == 62 && atl[0] == 71 && atl[2] == 66
        && (f["ramp"] as Float) > 3.2 && Feed.form(f) == -4 && Feed.last(f["rhr"]) == 44
        && Feed.mean(f["hrv"], 7) == 53;
}

(:test)
function feed_formSkipsMissingNewestDay(logger as Test.Logger) as Boolean {
    var f = {"ctl" => [50, 52, -1], "atl" => [40, 45, -1]};
    return Feed.form(f) == 7 && Feed.form(null) == null;
}

(:test)
function note_fingerprintChangesWithText(logger as Test.Logger) as Boolean {
    var a = Note.parse("A", "status: green\nx");
    var b = Note.parse("A", "status: green\ny");
    return !Note.fingerprint(a).equals(Note.fingerprint(b)) && Note.fingerprint(null).equals("");
}

(:test)
function feed_dayOfShiftsAnOldFeed(logger as Test.Logger) as Boolean {
    var f = {"d" => Feed.day(-1), "n" => [{"h" => "Y"}, {"h" => "T"}, null], "w" => [[], ["Run"], []]};
    var today = Feed.dayOf(f, 0);
    var tomorrow = Feed.dayOf(f, 1);
    var past = Feed.dayOf(f, 5);
    var old = Feed.dayOf({"d" => "2000-01-01", "n" => [{"h" => "x"}]}, 0);
    return Feed.age(f) == 1 && "T".equals((today[0] as Dictionary)["h"]) && (today[1] as Array).size() == 1
        && tomorrow[0] == null && past[0] == null && old[0] == null;
}

(:test)
function summary_keepsWhatTheGlanceDraws(logger as Test.Logger) as Boolean {
    var ctl = [] as Array<Number>;
    for (var i = 0; i < 20; i++) { ctl.add(50 + i); }
    var f = {"d" => Feed.day(0), "ctl" => ctl, "atl" => ctl, "n" => [Note.parse("Tempo", "status: amber"), null],
        "w" => [[], ["Long run · 100'"]]};
    var g = Summary.build(f);
    logger.debug(g.toString());
    return g["f"] == 0 && (g["c"] as Array).size() == 14 && (g["c"] as Array)[0] == 56
        && "amber".equals(g["s0"]) && "Tempo".equals(g["l0"]) && g["s1"] == null && "Long run · 100'".equals(g["l1"]);
}

(:test)
function round_widthIsWidestMidScreen(logger as Test.Logger) as Boolean {
    var mid = Round.width(466, 466, 218, 30);
    var top = Round.width(466, 466, 60, 30);
    var off = Round.width(466, 466, -5, 30);
    logger.debug(mid + " " + top);
    return mid > 460 && top < 330 && top > 250 && off == 0;
}

(:test)
function note_optionsRepeatUpToThree(logger as Test.Logger) as Boolean {
    var n = Note.parse("Lauf 40'", "plan: 40' locker\noption: 60' Rad Z2\nOption: Kraft Heim 25'\noption:\noption: 6x400 m\noption: zu viel");
    var o = n["o"] as Array;
    logger.debug(o.toString());
    var none = Note.parse("x", "plan: y");
    return o.size() == 3 && "60' Rad Z2".equals(o[0]) && "Kraft Heim 25'".equals(o[1]) && "6x400 m".equals(o[2])
        && none["o"] == null && "40' locker".equals(n["p"])
        && !Note.fingerprint(n).equals(Note.fingerprint(Note.parse("Lauf 40'", "plan: 40' locker")));
}

(:test)
function note_kindTakesBiggestWorkoutAndSumsLoad(logger as Test.Logger) as Boolean {
    var d = "2026-12-17";
    var run = {"category" => "WORKOUT", "type" => "Run", "icu_training_load" => 43, "start_date_local" => d + "T07:00:00"};
    var gym = {"category" => "WORKOUT", "type" => "WeightTraining", "icu_training_load" => 10.4, "start_date_local" => d + "T18:00:00"};
    var ride = {"category" => "WORKOUT", "type" => "VirtualRide", "start_date_local" => "2026-12-18T07:00:00"};
    var k = Note.kind([gym, run, ride], d);
    var b = Note.kind([ride], "2026-12-18");
    var none = Note.kind([run], "2026-12-19");
    logger.debug(k.toString() + b.toString());
    return "R".equals(k[0]) && k[1] == 53 && "B".equals(b[0]) && b[1] == 0 && "".equals(none[0]) && none[1] == 0;
}

(:test)
function feed_cacheFollowsStoredTime(logger as Test.Logger) as Boolean {
    var f = {"t" => 100, "d" => Feed.day(0), "n" => [{"h" => "A"}]};
    Feed.save(f);
    var same = Feed.load() == f;
    // A newer feed written by the background process: only Storage changed, not the cache.
    Application.Storage.setValue(Feed.KEY, {"t" => 200, "v" => Feed.VERSION, "d" => Feed.day(0), "n" => [{"h" => "B"}]});
    Application.Storage.setValue(Feed.TIME_KEY, 200);
    var g = Feed.load() as Dictionary;
    var fresh = "B".equals(((g["n"] as Array)[0] as Dictionary)["h"]);
    Application.Storage.deleteValue(Feed.KEY);
    Application.Storage.deleteValue(Feed.TIME_KEY);
    Application.Storage.deleteValue(Summary.KEY);
    var gone = Feed.load() == null;
    logger.debug([same, fresh, gone].toString());
    return same && fresh && gone;
}

(:test)
function publish_notificationTitleCarriesTheHeadline(logger as Test.Logger) as Boolean {
    var full = Note.parse("Tempo", "status: green\nplan: 5x1 km\nHRV normal.");
    var bare = Note.parse("", "plan: 40' easy");
    var empty = Note.parse(null, null);
    logger.debug([Publish.title(full, 0), Publish.text(full), Publish.title(empty, 1)].toString());
    return "Today: Tempo".equals(Publish.title(full, 0)) && "5x1 km\nHRV normal.".equals(Publish.text(full))
        && "Tomorrow: 40' easy".equals(Publish.title(bare, 1)) && Publish.text(bare).length() > 0
        && "Tomorrow: new coach note".equals(Publish.title(empty, 1)) && Publish.text(empty).length() > 0;
}
