import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.Time;

// Up to three small Intervals.icu requests, each narrowed with `fields`: wellness for the last 42
// days, the coach notes of the coming week (with their text), and the planned workouts of that week
// (without their text: a structured workout's description runs long, and the background has
// little memory, so they do not share a request with the notes). Then one compact feed in Storage.
// Due.FULL makes all three, Due.NOTES only the second and keeps the rest of the stored feed. Used
// by the background service and by the app; Due decides which and when.
(:background)
class Fetcher {
    static const LIMITED = "rate limited, later";
    private var _done as Method(ok as Boolean, msg as String) as Void;
    private var _days as Array<String>;
    private var _wellness as Dictionary?;
    private var _notes as Array?;

    function initialize(done as Method(ok as Boolean, msg as String) as Void) {
        _done = done;
        _days = Feed.days();
    }

    // what = Due.FULL or Due.NOTES.
    function start(what as Number) as Void {
        if ("demo".equals(Application.Properties.getValue("apiKey"))) {
            Feed.save(Demo.feed());
            finish(true, "ok");
            return;
        }
        var opts = options();
        if (opts == null) {
            finish(false, "no API key: set it in Garmin Connect");
            return;
        }
        if (Refusal.waiting(Time.now().value()) == 429) {
            finish(false, LIMITED);
            return;
        }
        if (what == Due.NOTES) {
            notes();
            return;
        }
        Communications.makeWebRequest(url("/wellness"), {
            "oldest" => _days[0],
            "newest" => _days[_days.size() - 1],
            "fields" => "id,ctl,atl,rampRate,hrv,restingHR"
        }, opts, method(:onWellness));
    }

    function onWellness(code as Number, data as Dictionary or String or Null) as Void {
        var recs = data as Object;
        if (code != 200 || !(recs instanceof Array)) {
            finish(false, failed("wellness", code));
            return;
        }
        _wellness = Feed.compactWellness(recs, _days);
        notes();
    }

    private function notes() as Void {
        calendar("NOTE", "category,name,description,start_date_local,external_id", method(:onNotes));
    }

    function onNotes(code as Number, data as Dictionary or String or Null) as Void {
        var events = data as Object;
        if (code != 200 || !(events instanceof Array)) {
            finish(false, failed("calendar", code));
            return;
        }
        var week = Feed.week();
        var notes = new [week.size()] as Array;
        for (var i = 0; i < week.size(); i++) {
            notes[i] = Note.pick(events, week[i]);
        }
        if (_wellness == null) {
            var f = Feed.load();
            if (f == null || Feed.age(f) != 0) {
                start(Due.FULL);  // midnight passed since Due looked
                return;
            }
            f["t"] = Time.now().value();
            f["n"] = notes;
            Feed.save(f);
            finish(true, "ok");
            return;
        }
        _notes = notes;
        calendar("WORKOUT", "category,name,type,start_date_local,moving_time,icu_training_load", method(:onWorkouts));
    }

    function onWorkouts(code as Number, data as Dictionary or String or Null) as Void {
        var events = data as Object;
        if (code != 200 || !(events instanceof Array)) {
            finish(false, failed("calendar", code));
            return;
        }
        var week = Feed.week();
        var wos = new [week.size()] as Array;
        var kinds = new [week.size()] as Array;
        for (var i = 0; i < week.size(); i++) {
            wos[i] = Note.workouts(events, week[i]);
            kinds[i] = Note.kind(events, week[i]);
        }
        var f = _wellness as Dictionary;
        f["t"] = Time.now().value();
        f["tw"] = f["t"];
        f["d"] = week[0];
        f["n"] = _notes;
        f["w"] = wos;
        f["x"] = kinds;
        _wellness = null;
        _notes = null;
        Feed.save(f);
        finish(true, "ok");
    }

    private function calendar(category as String, fields as String, done as Method) as Void {
        Communications.makeWebRequest(url("/events"), {
            "oldest" => Feed.day(0),
            "newest" => Feed.day(Feed.WEEK - 1),
            "category" => category,
            "fields" => fields
        }, options(), done);
    }

    private function finish(ok as Boolean, msg as String) as Void {
        Feed.setStatus(msg);
        _done.invoke(ok, msg);
    }

    // Also used by the stats screen's request (StatsFetch).
    static function url(path as String) as String {
        return "https://intervals.icu/api/v1/athlete/" + athlete() + path;
    }

    // The message for a failed request; also makes the next ones wait when Intervals.icu refused it.
    static function failed(what as String, code as Number) as String {
        Refusal.note(code);
        if (code == 401 || code == 403) {
            return "key refused (" + code + ")";
        }
        if (code == 429) {
            return LIMITED;
        }
        if (code == Communications.BLE_CONNECTION_UNAVAILABLE) {
            return "no phone connection";
        }
        return what + " failed (" + code + ")";
    }

    static function athlete() as String {
        var a = Application.Properties.getValue("athleteId");
        return a instanceof String && a.length() > 0 ? a : "0";
    }

    static function options() as Dictionary? {
        var key = Application.Properties.getValue("apiKey");
        if (!(key instanceof String) || key.length() == 0) {
            return null;
        }
        var b64 = StringUtil.convertEncodedString("API_KEY:" + key, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64
        });
        return {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => {"Authorization" => "Basic " + b64},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };
    }
}
