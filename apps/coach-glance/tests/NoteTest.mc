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
