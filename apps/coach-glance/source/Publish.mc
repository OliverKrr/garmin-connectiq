import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.Notifications;

// After a successful fetch: publish form as a complication and, when the coach note of today or
// tomorrow changed since the last fetch, raise a watch notification. Runs in the background
// service and in the app, so a watch face stays current between app opens.
(:background)
module Publish {
    const SEEN_KEY = "seen";

    function after(notify as Boolean) as Void {
        var f = Feed.load();
        complication(f);
        noteChanged(f, notify);
    }

    function complication(f as Dictionary?) as Void {
        if (!(Toybox has :Complications)) {
            return;
        }
        var form = Feed.form(f);
        try {
            Complications.updateComplication(0, {:value => form == null ? "--" : signed(form)});
        } catch (e) {
            // A watch without a subscribing face may refuse; nothing to do.
        }
    }

    // Remembers each day's note fingerprint; a change to one that was already seen notifies.
    // The very first fetch after install only records, so installing does not buzz.
    function noteChanged(f as Dictionary?, notify as Boolean) as Void {
        if (f == null) {
            return;
        }
        var seen = Application.Storage.getValue(SEEN_KEY);
        var first = !(seen instanceof Dictionary);
        var old = first ? {} : seen as Dictionary;
        var now = {} as Dictionary;
        var title = null;
        var note = null;
        var labels = ["n0", "n1"];
        var dates = [f["d"], Feed.day(1)];
        for (var i = 0; i < 2; i++) {
            var n = f[labels[i]] as Dictionary?;
            var fp = Note.fingerprint(n);
            now[dates[i]] = fp;
            if (title == null && n != null && fp.length() > 0 && !fp.equals(old[dates[i]])) {
                title = i == 0 ? "Coach · today" : "Coach · tomorrow";
                note = n;
            }
        }
        Application.Storage.setValue(SEEN_KEY, now as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
        if (first || title == null || !notify || !enabled() || !(Toybox has :Notifications)) {
            return;
        }
        var n = note as Dictionary;
        try {
            Notifications.showNotification(title, Note.str(n["h"]), {
                :body => Note.str(n["b"]),
                :dismissPrevious => true
            });
        } catch (e) {
        }
    }

    function enabled() as Boolean {
        return Application.Properties.getValue("notify") != false;
    }

    function signed(n as Number) as String {
        return n > 0 ? "+" + n : n.toString();
    }
}
