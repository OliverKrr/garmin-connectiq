import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;

// Who the requests are made for: the sign-in's access token (SignIn), or nobody while the sample data
// shows. Intervals.icu's tokens do not expire and have no refresh token. In the background too, so it
// stays small.
(:background)
module Access {
    const TOKEN_KEY = "tok";
    // true = made-up data (Demo) instead of an account, chosen in the menu.
    const DEMO_KEY = "demo";

    function token() as String? {
        var t = Application.Storage.getValue(TOKEN_KEY);
        return t instanceof String && t.length() > 0 ? t : null;
    }

    function demo() as Boolean {
        return token() == null && Application.Storage.getValue(DEMO_KEY) == true;
    }

    // Whether there is anything to show: an account or the sample data.
    function any() as Boolean {
        return token() != null || demo();
    }

    // Options for a GET, or null without a sign-in.
    function options() as Dictionary? {
        var t = token();
        return t == null ? null : {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => {"Authorization" => "Bearer " + t},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };
    }

    // What to say when Intervals.icu refuses: 401 = access is gone, 403 = this part was not allowed.
    function refused(code as Number) as String {
        return code == 401 ? "signed out: sign in again" : "not allowed: sign in again";
    }
}
