import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.StringUtil;

// Who the requests are made for: the sign-in's access token (SignIn), else the API key from the app
// settings, which versions before 1.1.0 used. Intervals.icu's tokens do not expire and have no refresh
// token. In the background too, so it stays small.
(:background)
module Access {
    const TOKEN_KEY = "tok";

    function token() as String? {
        var t = Application.Storage.getValue(TOKEN_KEY);
        return t instanceof String && t.length() > 0 ? t : null;
    }

    function key() as String? {
        var k = Application.Properties.getValue("apiKey");
        return k instanceof String && k.length() > 0 ? k : null;
    }

    function demo() as Boolean {
        return "demo".equals(key());
    }

    // The Authorization header, or null without any access.
    function header() as String? {
        var t = token();
        if (t != null) {
            return "Bearer " + t;
        }
        var k = key();
        return k == null ? null : "Basic " + StringUtil.convertEncodedString("API_KEY:" + k, {
            :fromRepresentation => StringUtil.REPRESENTATION_STRING_PLAIN_TEXT,
            :toRepresentation => StringUtil.REPRESENTATION_STRING_BASE64
        });
    }

    // Options for a GET, or null without any access.
    function options() as Dictionary? {
        var h = header();
        return h == null ? null : {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => {"Authorization" => h},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };
    }

    // What to say when Intervals.icu refuses: 401 = access is gone, 403 = this part was not allowed.
    function refused(code as Number) as String {
        if (token() == null) {
            return "key refused (" + code + ")";
        }
        return code == 401 ? "signed out: sign in again" : "not allowed: sign in again";
    }
}
