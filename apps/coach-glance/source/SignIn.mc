import Toybox.Application;
import Toybox.Communications;
import Toybox.Cryptography;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// The sign-in with Intervals.icu: OAuth 2 with PKCE as a public client, so there is no client secret
// and no server of ours. The phone shows the consent page, the watch gets a one-time code (valid for 2
// minutes) and exchanges it for the access token itself. In the app only, never in the background.
//
// One instance lives as long as the app: Garmin delivers a login that was finished after the app closed
// at the next start, so start() registers for it each time.
class SignIn {
    static const CLIENT_ID = "3004";
    // Garmin Connect catches the result only at this address; it is never loaded.
    static const REDIRECT = "http://localhost";
    static const SCOPE = "ACTIVITY:READ,WELLNESS:READ,CALENDAR:READ";
    static const VERIFIER_KEY = "pkce";
    static const TIMEOUT = 180;
    // START again sooner is a double press; later it sends the login to the phone once more.
    static const RESEND = 5;

    enum { IDLE, PHONE, EXCHANGE, FAILED }

    private static var _it as SignIn?;

    var state as Number = IDLE;
    var error as String = "";
    // Whether SignInView is on screen: then success closes it, and the week loads as it shows again.
    var shown as Boolean = false;
    private var _view as CoachView?;
    private var _since as Number = 0;
    private var _timer as Timer.Timer?;

    static function it() as SignIn {
        if (_it == null) {
            _it = new SignIn();
        }
        return _it as SignIn;
    }

    function initialize() {
    }

    // At app start, with the view to refresh after a login.
    function start(view as CoachView) as Void {
        _view = view;
        Communications.registerForOAuthMessages(method(:onLogin));
    }

    function request() as Void {
        var now = Time.now().value();
        if (state == EXCHANGE || (state == PHONE && now - _since < RESEND)) {
            return;
        }
        if (!System.getDeviceSettings().phoneConnected) {
            fail("No phone connection.");
            return;
        }
        // A login sent again keeps its verifier, so that either of the two phone notifications works.
        var v = Application.Storage.getValue(VERIFIER_KEY);
        if (state != PHONE || !(v instanceof String)) {
            v = Pkce.verifier();
            Application.Storage.setValue(VERIFIER_KEY, v);
        }
        state = PHONE;
        _since = now;
        stopTimer();
        _timer = new Timer.Timer();
        (_timer as Timer.Timer).start(method(:onTimeout), TIMEOUT * 1000, false);
        Communications.makeOAuthRequest("https://intervals.icu/oauth/authorize", {
            "client_id" => CLIENT_ID,
            "redirect_uri" => REDIRECT,
            "response_type" => "code",
            "scope" => SCOPE,
            "code_challenge" => Pkce.challenge(v as String),
            "code_challenge_method" => "S256"
        }, REDIRECT, Communications.OAUTH_RESULT_TYPE_URL, {"code" => "code", "error" => "error"});
        WatchUi.requestUpdate();
    }

    // No answer yet. A later one still counts: the verifier stays.
    function onTimeout() as Void {
        _timer = null;
        if (state == PHONE) {
            fail("No answer from the phone.");
        }
    }

    function onLogin(msg as Communications.OAuthMessage) as Void {
        stopTimer();
        var d = msg.data as Object?;
        var code = d instanceof Dictionary ? d["code"] : null;
        var v = Application.Storage.getValue(VERIFIER_KEY);
        if (!(code instanceof String) || code.length() == 0) {
            fail("Sign-in cancelled.");
            return;
        }
        if (!(v instanceof String)) {
            return;  // a second answer to a login that is already done
        }
        state = EXCHANGE;
        WatchUi.requestUpdate();
        Communications.makeWebRequest("https://intervals.icu/api/oauth/token", {
            "client_id" => CLIENT_ID,
            "code" => code,
            "code_verifier" => v
        }, {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => {"Content-Type" => Communications.REQUEST_CONTENT_TYPE_URL_ENCODED},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onToken));
    }

    function onToken(code as Number, data as Dictionary or String or Null) as Void {
        var d = data as Object?;
        var t = code == 200 && d instanceof Dictionary ? d["access_token"] : null;
        if (!(t instanceof String) || t.length() == 0) {
            fail(code == 400 ? "The sign-in took too long." : "Sign-in failed (" + code + ").");
            return;
        }
        Application.Storage.deleteValue(VERIFIER_KEY);
        Account.changed();
        Application.Storage.setValue(Access.TOKEN_KEY, t);
        Application.Storage.deleteValue(Access.DEMO_KEY);
        state = IDLE;
        if (shown) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
        } else if (_view != null) {
            (_view as CoachView).refresh();
        }
    }

    // Ends the access at Intervals.icu too. Without a connection nothing changes, so that no token
    // stays valid unnoticed; any answer counts, because an unknown token is gone already.
    function signOut() as Void {
        var t = Access.token();
        if (t == null) {
            return;
        }
        Communications.makeWebRequest("https://intervals.icu/api/v1/disconnect-app", null, {
            :method => Communications.HTTP_REQUEST_METHOD_DELETE,
            :headers => {"Authorization" => "Bearer " + t},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onSignedOut));
    }

    function onSignedOut(code as Number, data as Dictionary or String or Null) as Void {
        if (!answered(code)) {
            Feed.setStatus("sign-out failed: no connection");
        } else {
            Application.Storage.deleteValue(Access.TOKEN_KEY);
            Account.changed();
        }
        WatchUi.requestUpdate();
    }

    // Whether a response code means that the server answered: an HTTP status, or a body the watch could
    // not read (-400), as an empty one.
    static function answered(code as Number) as Boolean {
        return (code >= 200 && code < 500) || code == Communications.INVALID_HTTP_BODY_IN_NETWORK_RESPONSE;
    }

    private function fail(msg as String) as Void {
        stopTimer();
        state = FAILED;
        error = msg;
        WatchUi.requestUpdate();
    }

    private function stopTimer() as Void {
        if (_timer != null) {
            (_timer as Timer.Timer).stop();
            _timer = null;
        }
    }
}

// Everything stored belongs to one account, so a sign-in or sign-out starts empty.
module Account {
    // Sample data for a look without an account. A sign-in ends it too.
    function sample(on as Boolean) as Void {
        changed();
        if (on) {
            Application.Storage.setValue(Access.DEMO_KEY, true);
        } else {
            Application.Storage.deleteValue(Access.DEMO_KEY);
        }
    }

    function changed() as Void {
        var keys = [Feed.KEY, Feed.TIME_KEY, Feed.STATUS_KEY, Summary.KEY, Stats.KEY, Publish.SEEN_KEY];
        for (var i = 0; i < keys.size(); i++) {
            Application.Storage.deleteValue(keys[i] as String);
        }
        Feed._cache = null;
        Refusal.keyChanged();
        Publish.complication(null);
    }
}

// Proof Key for Code Exchange (RFC 7636), method S256.
module Pkce {
    // 32 random bytes as 43 characters.
    function verifier() as String {
        return base64Url(Cryptography.randomBytes(32));
    }

    function challenge(verifier as String) as String {
        var hash = new Cryptography.Hash({:algorithm => Cryptography.HASH_SHA256});
        hash.update(StringUtil.convertEncodedString(verifier, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY
        }) as ByteArray);
        return base64Url(hash.digest());
    }

    function base64Url(bytes as ByteArray) as String {
        var chars = (StringUtil.convertEncodedString(bytes, {
            :fromRepresentation => StringUtil.REPRESENTATION_BYTE_ARRAY,
            :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64
        }) as String).toCharArray();
        var out = "";
        for (var i = 0; i < chars.size(); i++) {
            var c = chars[i];
            if (c == '+') {
                out += "-";
            } else if (c == '/') {
                out += "_";
            } else if (c != '=' && c != '\n' && c != '\r') {
                out += c;
            }
        }
        return out;
    }
}

// Says what the app reads before the login, then where it stands. START or a tap sends the login to
// the phone, BACK leaves; a login under way goes on.
class SignInView extends WatchUi.View {
    function initialize() {
        View.initialize();
    }

    static function open() as Void {
        var s = SignIn.it();
        if (s.state == SignIn.FAILED) {
            s.state = SignIn.IDLE;
        }
        WatchUi.pushView(new SignInView(), new SignInDelegate(), WatchUi.SLIDE_UP);
    }

    function onShow() as Void {
        SignIn.it().shown = true;
    }

    function onHide() as Void {
        SignIn.it().shown = false;
    }

    // Title, text and hint for a state.
    static function words(state as Number, error as String) as [String, String, String] {
        if (state == SignIn.PHONE) {
            return ["On your phone", "Open the notification, sign in to Intervals.icu and allow all three.", "START: send again"];
        }
        if (state == SignIn.EXCHANGE) {
            return ["Signing in…", "Almost done.", ""];
        }
        if (state == SignIn.FAILED) {
            return ["Not signed in", error, "START: try again"];
        }
        return ["Sign in", "With Intervals.icu. Reads fitness, HRV, activities and calendar, changes nothing.", "START: sign in"];
    }

    // The text's box on a screen of w x h: x, y, width, height.
    static function box(w as Number, h as Number) as [Number, Number, Number, Number] {
        return [w * 12 / 100, h * 31 / 100, w * 76 / 100, h * 42 / 100];
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var t = words(SignIn.it().state, SignIn.it().error);
        var b = box(w, h);
        dc.setColor(Style.TEXT, Graphics.COLOR_BLACK);
        dc.clear();
        dc.drawText(w / 2, h * 22 / 100, Graphics.FONT_SMALL, t[0], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        Pages.text(dc, t[1], Style.SOFT, [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY], b[0], b[1], b[2], b[3]);
        dc.setColor(Style.FITNESS, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 82 / 100, Graphics.FONT_XTINY, t[2], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class SignInDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    // START and a tap.
    function onSelect() as Boolean {
        SignIn.it().request();
        return true;
    }
}

class SignOutDelegate extends WatchUi.ConfirmationDelegate {
    function initialize() {
        ConfirmationDelegate.initialize();
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            SignIn.it().signOut();
        }
        return true;
    }
}
