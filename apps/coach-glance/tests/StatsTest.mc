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
function stats_volumePerSportAndWeek(logger as Test.Logger) as Boolean {
    var ms = ["2026-11-30", "2026-12-07", "2026-12-14", "2026-12-21"];
    var v = Stats.noVolume(4);
    Stats.addVolume(v, [
        {"start_date_local" => "2026-12-06T23:10:00", "type" => "TrailRun", "moving_time" => 3600},
        {"start_date_local" => "2026-12-07T06:00:00", "type" => "VirtualRide", "moving_time" => 1800},
        {"start_date_local" => "2026-12-13T18:00:00", "type" => "WeightTraining", "moving_time" => 0, "elapsed_time" => 2700},
        {"start_date_local" => "2026-12-13T19:00:00", "type" => "AlpineSki", "moving_time" => 7200},
        {"id" => "strava-stub"},
        {"start_date_local" => "2026-11-29T10:00:00", "type" => "Run", "moving_time" => 999},
        {"start_date_local" => "2026-12-14T00:00:00", "type" => "Run", "moving_time" => 999}
    ], ms, 0, 2);
    // The next piece brings the activity on the border again: it counts once.
    Stats.addVolume(v, [
        {"start_date_local" => "2026-12-14T00:00:00", "type" => "Run", "moving_time" => 1200},
        {"start_date_local" => "2026-12-22T00:00:00", "type" => "Run", "moving_time" => 6000}
    ], ms, 2, 4);
    Stats.toMinutes(v);
    var all = Stats.volume(v);
    var avg = Stats.avgVolume(v, 13);
    logger.debug([v, all, avg].toString());
    // Averages: the three complete weeks, not the running one.
    return all[0] == 60 && all[1] == 30 + 45 + 120 && all[2] == 20 && all[3] == 100
        && (v["S"] as Array)[1] == 45 && avg[0] == 27 && avg[1] == 10 && avg[2] == 15 && avg[3] == 40;
}

(:test)
function stats_mondaysEndThisWeek(logger as Test.Logger) as Boolean {
    var ms = Stats.mondays();
    var back = Stats.sinceMonday();
    logger.debug([ms[0], ms[ms.size() - 1], back].toString());
    return ms.size() == Stats.WEEKS && Feed.day(-back).equals(ms[ms.size() - 1])
        && Feed.day(-back - 7 * (Stats.WEEKS - 1)).equals(ms[0]) && back >= 0 && back <= 6;
}

(:test)
function stats_keptVolumeShiftsAndClearsRecentWeeks(logger as Test.Logger) as Boolean {
    var v = Stats.noVolume(Stats.WEEKS);
    var run = v["R"] as Array<Number>;
    for (var i = 0; i < Stats.WEEKS; i++) { run[i] = i; }
    var s = {"m" => "2025-12-29", "v" => v};
    var same = Stats.keptVolume(s, "2025-12-29") as Dictionary;
    var next = Stats.keptVolume(s, "2026-01-05") as Dictionary;
    var a = same["R"] as Array<Number>;
    var b = next["R"] as Array<Number>;
    var last = Stats.WEEKS - Stats.RECENT;
    logger.debug([a[3], b[3], a[last - 1], a[last], b[last]].toString());
    // The clock change in March lies between these two Mondays.
    var spring = Stats.weeksBefore("2026-04-06", 2);
    return a[3] == 180 && b[3] == 240 && a[last - 1] == (last - 1) * 60 && a[last] == 0 && b[last] == 0
        && Stats.keptVolume(s, "2026-02-09") == null && Stats.keptVolume(null, "2025-12-29") == null
        && "2026-03-23".equals(spring) && run[3] == 3;
}
