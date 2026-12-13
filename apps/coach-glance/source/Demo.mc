import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;

// API key "demo": a made-up feed instead of Intervals.icu, for trying the app without an account
// and for Store screenshots.
(:background)
module Demo {
    function feed() as Dictionary {
        var n = Feed.DAYS;
        var ctl = new [n] as Array<Number>;
        var atl = new [n] as Array<Number>;
        var hrv = new [n] as Array<Number>;
        var rhr = new [n] as Array<Number>;
        for (var i = 0; i < n; i++) {
            var wave = Math.sin(i * 0.55);
            ctl[i] = (52 + i * 0.25).toNumber();
            atl[i] = (ctl[i] + 6 + wave * 12 + (i % 7 == 6 ? 8 : 0)).toNumber();
            hrv[i] = (56 + Math.sin(i * 0.9) * 5).toNumber();
            rhr[i] = 42 + i % 3;
        }
        return {
            "t" => Time.now().value(), "d" => Feed.day(0),
            "ctl" => ctl, "atl" => atl, "hrv" => hrv, "rhr" => rhr, "ramp" => 3.4,
            "n0" => Note.parse("Tempo, but with the brakes on",
                "status: amber\nHRV slightly under your average, resting HR normal. Run the session; if your legs feel heavy after the warm-up, stay at the floor.\nfloor: 30' easy Z2\nplan: 5x1 km @ 4:05, 2' jog\nceiling: +2 reps, only if RHR < 46"),
            "n1" => Note.parse("Easy long run", "status: green\nKeep it conversational, fuel from minute 45.\nplan: 1:40 Z2, 60 g carbs/h"),
            "w0" => ["5x1k Tempo · 55'"], "w1" => ["Long run · 100'"]
        };
    }
}
