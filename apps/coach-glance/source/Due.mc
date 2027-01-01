import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;

// What to ask Intervals.icu for, and when. Its API terms (9.1, 9.2) want apps to cache and not to
// poll more than needed, and all users of an app share one daily limit, so the values are fetched
// when they can have changed and the background looks for a new coach note in between:
//   FULL   wellness, notes and planned workouts (3 requests): a new day, 5 minutes after an activity
//          (its load needs time to arrive), hourly in the morning until today's HRV is there, else
//          every FULL_AGE
//   NOTES  the coach notes alone (1 request): every refreshMin minutes in the morning until today's
//          note is there, then every NOTES_AGE
//   NONE   nothing, always between NIGHT_FROM and NIGHT_TO in the background
// Everything is read from Storage meanwhile. tests/DueTest.mc counts the requests of a whole day.
(:background)
module Due {
    enum { NONE, NOTES, FULL }

    const NIGHT_FROM = 23;
    const NIGHT_TO = 5;
    const FULL_AGE = 4 * 3600;
    const NOTES_AGE = 2 * 3600;
    // An opened app may be more current than the background: someone is looking.
    const OPEN_FULL_AGE = 3600;
    const OPEN_NOTES_AGE = 600;
    const ACTIVITY_DELAY = 300;

    // When the last activity ended, epoch seconds (RefreshService).
    const ACTIVITY_KEY = "act";

    // For the background: every = the refreshMin setting in seconds.
    function background(f as Dictionary?, now as Number, hour as Number, act as Number, every as Number) as Number {
        if (hour >= NIGHT_FROM || hour < NIGHT_TO) {
            return NONE;
        }
        if (full(f, now, hour, act, FULL_AGE)) {
            return FULL;
        }
        var feed = f as Dictionary;
        var waiting = hour < 11 && Feed.dayAt(feed, 0, 0)[0] == null;
        var pace = waiting || every > NOTES_AGE ? every : NOTES_AGE;
        // Background events drift by some seconds; without the slack a check would slip to the next one.
        return now - (feed["t"] as Number) >= pace - 120 ? NOTES : NONE;
    }

    // For the app when it opens.
    function open(f as Dictionary?, now as Number, hour as Number, act as Number) as Number {
        if (full(f, now, hour, act, OPEN_FULL_AGE)) {
            return FULL;
        }
        return now - ((f as Dictionary)["t"] as Number) > OPEN_NOTES_AGE ? NOTES : NONE;
    }

    function full(f as Dictionary?, now as Number, hour as Number, act as Number, maxAge as Number) as Boolean {
        if (f == null || Feed.age(f) != 0 || !(f["tw"] instanceof Number)) {
            return true;
        }
        var at = f["tw"] as Number;
        if (now < at || now - at >= maxAge) {
            return true;
        }
        if (at < act + ACTIVITY_DELAY && now >= act + ACTIVITY_DELAY) {
            return true;
        }
        // Today's HRV comes with the first sync after waking. Yesterday's tells that there is one.
        var hrv = f["hrv"];
        return hour < 12 && now - at >= 3600 && hrv instanceof Array && hrv.size() > 1
            && hrv[hrv.size() - 1] == -1 && hrv[hrv.size() - 2] != -1;
    }

    function lastActivity() as Number {
        var a = Application.Storage.getValue(ACTIVITY_KEY);
        return a instanceof Number ? a : 0;
    }
}

// How long to leave Intervals.icu alone after it refused a request. Apart from Due because the glance
// needs it too (CoachApp.onSettingsChanged can run there), and Due would pull the feed's code in.
(:background, :glance)
module Refusal {
    // [until, HTTP code]
    const KEY = "wait";

    // Remembers a refusal. A watch app cannot read the Retry-After header, so a 429 waits an hour,
    // the app included; a refused key stops only the background, for six hours.
    function note(code as Number) as Void {
        if (code == 429) {
            Application.Storage.setValue(KEY, [Time.now().value() + 3600, code]);
        } else if (code == 401 || code == 403) {
            Application.Storage.setValue(KEY, [Time.now().value() + 6 * 3600, code]);
        }
    }

    // The sign-in was ended at Intervals.icu: the background stops asking. An opened app still tries, and
    // a success or a new sign-in clears this (keyChanged).
    function ended() as Void {
        Application.Storage.setValue(KEY, [Time.now().value() + 30 * 86400, 401]);
    }

    // The code of a refusal that still holds, or 0.
    function waiting(now as Number) as Number {
        var w = Application.Storage.getValue(KEY);
        if (!(w instanceof Array) || w.size() != 2) {
            return 0;
        }
        return now < (w[0] as Number) ? w[1] as Number : 0;
    }

    // Changed settings may hold a new key; a rate limit stays.
    function keyChanged() as Void {
        if (waiting(Time.now().value()) != 429) {
            Application.Storage.deleteValue(KEY);
        }
    }
}
