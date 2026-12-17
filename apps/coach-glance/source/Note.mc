import Toybox.Lang;

// The coach note: one Intervals.icu NOTE event per day. Its name is the headline; its description
// holds optional keyed lines (status, floor, plan, ceiling, option) and free text, which is the body.
//
//   status: amber
//   HRV a bit low, resting HR normal. Run it, but stay at the floor if your legs are heavy.
//   floor: 30' easy Z2
//   plan: 5x1 km @ 4:05, 2' jog
//   ceiling: +2 reps, only if RHR < 46
//   option: 60' bike Z2
//   option: gym 30', upper body
//
// Any coach can write it; a note without keys still shows as headline plus text. This format is
// the app's public contract (README, "The coach note").
(:background)
module Note {
    const MAX_BODY = 420;
    const MAX_FIELD = 120;
    // option lines: alternatives to the plan (another sport, another kind of session).
    const MAX_OPTIONS = 3;
    const MAX_OPTION = 60;
    // A note written by coachctl carries this external id prefix plus the date.
    const COACH_PREFIX = "coach-watch-";

    // {"h" headline, "s" status (green/amber/red or null), "b" body, "f" floor, "p" plan, "c" ceiling,
    //  "o" options (Array of String, only when there is one)}
    function parse(name as String?, desc as String?) as Dictionary {
        var out = {"h" => clip(trim(name == null ? "" : name), 80)} as Dictionary;
        var body = "";
        var lines = desc == null ? [] : splitLines(desc);
        for (var i = 0; i < lines.size(); i++) {
            var line = trim(lines[i] as String);
            if (line.length() == 0) {
                continue;
            }
            var key = keyOf(line);
            if (key != null) {
                var value = trim(line.substring(line.find(":") + 1, line.length()) as String);
                if (key.equals("status")) {
                    out["s"] = normStatus(value);
                } else if (key.equals("option")) {
                    var opts = (out["o"] == null ? [] : out["o"]) as Array;
                    if (value.length() > 0 && opts.size() < MAX_OPTIONS) {
                        opts.add(clip(value, MAX_OPTION));
                        out["o"] = opts;
                    }
                } else {
                    out[key.substring(0, 1)] = clip(value, MAX_FIELD);
                }
            } else {
                body = body.length() == 0 ? line : body + " " + line;
            }
        }
        if (body.length() > 0) {
            out["b"] = clip(body, MAX_BODY);
        }
        return out;
    }

    // "status", "floor", "plan", "ceiling" or "option" when the line starts with that key and a colon.
    function keyOf(line as String) as String? {
        var colon = line.find(":");
        if (colon == null || colon < 4 || colon > 8) {
            return null;
        }
        var k = trim(line.substring(0, colon) as String).toLower();
        if (k.equals("status") || k.equals("floor") || k.equals("plan") || k.equals("ceiling")
                || k.equals("option")) {
            return k;
        }
        return null;
    }

    function normStatus(v as String) as String? {
        var s = v.toLower();
        if (s.find("green") == 0 || s.find("grün") == 0 || s.find("gruen") == 0) { return "green"; }
        if (s.find("amber") == 0 || s.find("yellow") == 0 || s.find("gelb") == 0) { return "amber"; }
        if (s.find("red") == 0 || s.find("rot") == 0) { return "red"; }
        return null;
    }

    // The coach note of one day out of a list of calendar events: the one coachctl wrote
    // (external id coach-watch-<date>), else one with keyed lines, else the first NOTE.
    function pick(events as Array, date as String) as Dictionary? {
        var first = null;
        var keyed = null;
        for (var i = 0; i < events.size(); i++) {
            var e = events[i];
            if (!(e instanceof Dictionary) || !onDay(e, date) || !"NOTE".equals(e["category"])) {
                continue;
            }
            var n = parse(e["name"] as String?, e["description"] as String?);
            var ext = e["external_id"];
            if (ext instanceof String && ext.find(COACH_PREFIX) == 0) {
                return n;
            }
            if (keyed == null && (n["s"] != null || n["p"] != null)) {
                keyed = n;
            }
            if (first == null) {
                first = n;
            }
        }
        return keyed != null ? keyed : first;
    }

    // Today's planned workouts as short lines, e.g. "5x1k · 55'".
    function workouts(events as Array, date as String) as Array<String> {
        var out = [] as Array<String>;
        for (var i = 0; i < events.size(); i++) {
            var e = events[i];
            if (!(e instanceof Dictionary) || !onDay(e, date) || !"WORKOUT".equals(e["category"])) {
                continue;
            }
            var name = e["name"];
            var line = name instanceof String ? clip(name, 40) : "Workout";
            var secs = e["moving_time"];
            if (secs instanceof Number && secs > 0) {
                line = line + " · " + (secs / 60) + "'";
            }
            out.add(line);
        }
        return out;
    }

    // The day's planned training as [sport, load]: the sport of its biggest workout ("R" run,
    // "B" bike, "S" strength, "O" other, "" none) and the summed Intervals training load.
    function kind(events as Array, date as String) as Array {
        var sport = "";
        var top = -1;
        var sum = 0;
        for (var i = 0; i < events.size(); i++) {
            var e = events[i];
            if (!(e instanceof Dictionary) || !onDay(e, date) || !"WORKOUT".equals(e["category"])) {
                continue;
            }
            var l = e["icu_training_load"];
            var load = l instanceof Number ? l : (l instanceof Float || l instanceof Double ? l.toNumber() : 0);
            sum += load;
            if (load > top) {
                top = load;
                sport = sportOf(e["type"]);
            }
        }
        return [sport, sum];
    }

    function sportOf(t) as String {
        if (!(t instanceof String)) {
            return "O";
        }
        if (t.find("Run") != null) { return "R"; }
        if (t.find("Ride") != null) { return "B"; }
        if (t.equals("WeightTraining")) { return "S"; }
        return "O";
    }

    // A short fingerprint for "did the note change": headline, status, body, plan and options.
    function fingerprint(n as Dictionary?) as String {
        if (n == null) {
            return "";
        }
        return str(n["h"]) + "|" + str(n["s"]) + "|" + str(n["b"]) + "|" + str(n["p"])
            + (n["o"] instanceof Array ? "|" + (n["o"] as Array).toString() : "");
    }

    function onDay(e as Dictionary, date as String) as Boolean {
        var start = e["start_date_local"];
        return start instanceof String && start.find(date) == 0;
    }

    function str(v) as String {
        return v instanceof String ? v : "";
    }

    function clip(s as String, max as Number) as String {
        return s.length() <= max ? s : (s.substring(0, max - 1) as String) + "…";
    }

    function splitLines(s as String) as Array<String> {
        var out = [] as Array<String>;
        var rest = s;
        while (true) {
            var nl = rest.find("\n");
            if (nl == null) {
                out.add(rest);
                return out;
            }
            out.add(rest.substring(0, nl) as String);
            rest = rest.substring(nl + 1, rest.length()) as String;
        }
        return out;
    }

    function trim(s as String) as String {
        var chars = s.toCharArray();
        var a = 0;
        var b = chars.size();
        while (a < b && isSpace(chars[a])) { a++; }
        while (b > a && isSpace(chars[b - 1])) { b--; }
        return s.substring(a, b) as String;
    }

    function isSpace(c as Char) as Boolean {
        return c == ' ' || c == '\t' || c == '\r' || c == '\n';
    }
}
