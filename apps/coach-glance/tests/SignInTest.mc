import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Test;
import Toybox.Time;

// The example of RFC 7636, appendix B.
(:test)
function pkce_challengeOfTheRfc(logger as Test.Logger) as Boolean {
    var c = Pkce.challenge("dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk");
    logger.debug(c);
    return "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM".equals(c);
}

(:test)
function pkce_verifierIsRandomAndUrlSafe(logger as Test.Logger) as Boolean {
    for (var i = 0; i < 20; i++) {
        var v = Pkce.verifier();
        if (v.length() != 43 || v.find("+") != null || v.find("/") != null || v.find("=") != null || v.equals(Pkce.verifier())) {
            logger.debug(v);
            return false;
        }
    }
    return true;
}

(:test)
function access_signInGoesBeforeTheSampleData(logger as Test.Logger) as Boolean {
    Application.Storage.deleteValue(Access.TOKEN_KEY);
    Application.Storage.deleteValue(Access.DEMO_KEY);
    var none = !Access.any() && Access.options() == null;
    Account.sample(true);
    var sample = Access.demo() && Access.any() && Access.options() == null;
    Application.Storage.setValue(Access.TOKEN_KEY, "t1");
    var o = Access.options() as Dictionary;
    var token = !Access.demo() && "Bearer t1".equals((o[:headers] as Dictionary)["Authorization"]);
    Application.Storage.deleteValue(Access.TOKEN_KEY);
    Account.sample(false);
    logger.debug([none, sample, token].toString());
    return none && sample && token && !Access.any();
}

// UP and DOWN reach the chart between the last day and today, both ways round.
(:test)
function week_buttonsReachTheChart(logger as Test.Logger) as Boolean {
    var v = new CoachView();
    v.day = 0;
    v.step(-1);
    var up = v.day;
    v.step(-1);
    var last = v.day;
    v.step(1);
    var down = v.day;
    v.step(1);
    logger.debug([up, last, down, v.day].toString());
    return up == CoachView.CHART && last == Feed.WEEK - 1 && down == CoachView.CHART && v.day == 0;
}

// A token answer stores the token, forgets the verifier and empties what belonged to another account.
(:test)
function signIn_tokenStartsEmpty(logger as Test.Logger) as Boolean {
    var s = new SignIn();
    Application.Storage.setValue(SignIn.VERIFIER_KEY, "v");
    Application.Storage.setValue(Stats.KEY, {"t" => 1});
    Application.Storage.setValue(Feed.TIME_KEY, 1);
    s.onToken(400, {"error" => "x"});
    var failed = s.state == SignIn.FAILED && Access.token() == null && Application.Storage.getValue(Stats.KEY) != null;
    s.onToken(200, {"access_token" => "t2", "scope" => SignIn.SCOPE});
    var ok = "t2".equals(Access.token()) && s.state == SignIn.IDLE && Application.Storage.getValue(Stats.KEY) == null
        && Application.Storage.getValue(Feed.TIME_KEY) == null && Application.Storage.getValue(SignIn.VERIFIER_KEY) == null;
    Feed.setStatus("x");
    s.onSignedOut(-104, null);  // no phone: still signed in
    var kept = Access.token() != null;
    s.onSignedOut(200, null);
    var gone = Access.token() == null;
    Application.Storage.deleteValue(Feed.STATUS_KEY);
    logger.debug([failed, ok, kept, gone].toString());
    return failed && ok && kept && gone && SignIn.answered(401) && SignIn.answered(-400) && !SignIn.answered(503);
}

// Every text of the sign-in screen fits uncut, also on the smallest watch (CIQ_DEVICE=fr255s just test).
(:test)
function signIn_textsFitTheScreen(logger as Test.Logger) as Boolean {
    var d = System.getDeviceSettings();
    var b = SignInView.box(d.screenWidth, d.screenHeight);
    for (var i = SignIn.IDLE; i <= SignIn.FAILED; i++) {
        var t = SignInView.words(i, "No answer from the phone.")[1];
        if (Pages.fits(t, Graphics.FONT_XTINY, b[2], b[3]) == null) {
            logger.debug("cut: " + t);
            return false;
        }
    }
    return true;
}

// Access ended at Intervals.icu: the background waits for a new sign-in instead of asking again.
(:test)
function access_endedStopsTheBackground(logger as Test.Logger) as Boolean {
    Application.Storage.setValue(Access.TOKEN_KEY, "t3");
    var msg = Fetcher.failed("wellness", 401);
    var later = Refusal.waiting(Time.now().value() + 7 * 86400);
    Refusal.keyChanged();
    var cleared = Refusal.waiting(Time.now().value());
    Application.Storage.deleteValue(Access.TOKEN_KEY);
    return "signed out: sign in again".equals(msg) && later == 401 && cleared == 0;
}
