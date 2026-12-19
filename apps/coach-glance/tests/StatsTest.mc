import Toybox.Lang;
import Toybox.Test;

(:test)
function stats_compactPlacesWeeksByMonday(logger as Test.Logger) as Boolean {
    var ms = ["2026-11-30", "2026-12-07", "2026-12-14"];
    var data = {"rows" => [
        {"date" => "2026-12-07", "activities" => 0, "activity" => {},
            "wellness" => {"ctl" => {"avg" => 50.4}, "atl" => {"avg" => 61.6}, "hrv" => {"avg" => 55.0}}},
        {"date" => "2026-12-14T00:00:00", "activities" => 3,
            "activity" => {"icu_training_load" => {"count" => 3, "total" => 182.6, "avg" => 60.9}},
            "wellness" => {"ctl" => {"avg" => 52.0}, "restingHR" => {"avg" => 44.4}}},
        {"date" => "2026-01-05", "activity" => {"icu_training_load" => {"total" => 999}}}
    ]};
    var s = Stats.compact(data, ms);
    var load = s["load"] as Array;
    var ctl = s["ctl"] as Array;
    var atl = s["atl"] as Array;
    var rhr = s["rhr"] as Array;
    logger.debug(s.toString());
    // Before the first row: -1; a row without activities: load 0; missing wellness: -1.
    return load[0] == -1 && load[1] == 0 && load[2] == 183 && ctl[1] == 50 && atl[1] == 62
        && atl[2] == -1 && rhr[2] == 44 && "2026-11-30".equals(s["m"]);
}

(:test)
function stats_meanSdRollingAndAverageLoad(logger as Test.Logger) as Boolean {
    var ms = Stats.meanSd([50, -1, 54, 52]) as Array<Float>;
    var r = Stats.rolling([10, -1, 20, 30, -1], 2);
    var avg = Stats.avgLoad([100, 200, -1, 300, 50], 3);
    logger.debug([ms, r, avg].toString());
    var sdOk = ms[1] > 1.63 && ms[1] < 1.64;
    return ms[0] == 52.0 && sdOk && r[0] == 10 && r[1] == 10 && r[2] == 20 && r[3] == 25 && r[4] == 30
        && avg == 250 && Stats.meanSd([5, -1]) == null && Stats.avgLoad([7], 4) == null;
}

(:test)
function stats_mondaysEndThisWeek(logger as Test.Logger) as Boolean {
    var ms = Stats.mondays();
    var back = Stats.sinceMonday();
    logger.debug([ms[0], ms[ms.size() - 1], back].toString());
    return ms.size() == Stats.WEEKS && Feed.day(-back).equals(ms[ms.size() - 1])
        && Feed.day(-back - 7 * (Stats.WEEKS - 1)).equals(ms[0]) && back >= 0 && back <= 6;
}
