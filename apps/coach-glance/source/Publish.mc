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
        var day = 0;
        var note = null;
        var dates = [Feed.day(0), Feed.day(1)];
        for (var i = 0; i < 2; i++) {
            var n = Feed.dayOf(f, i)[0] as Dictionary?;
            var fp = Note.fingerprint(n);
            now[dates[i]] = fp;
            if (note == null && n != null && fp.length() > 0 && !fp.equals(old[dates[i]])) {
                day = i;
                note = n;
            }
        }
        Application.Storage.setValue(SEEN_KEY, now as Dictionary<Application.PropertyKeyType, Application.PropertyValueType>);
        if (first || note == null || !notify || !enabled() || !(Toybox has :Notifications)) {
            return;
        }
        var n = note as Dictionary;
        try {
            Notifications.showNotification(title(n, day), day == 0 ? "Coach, today" : "Coach, tomorrow", {
                :body => text(n),
                :actions => [{:label => "Open", :data => "open"}],
                :dismissPrevious => true
            });
        } catch (e) {
        }
    }

    // The watch first shows the icon and this title alone; the subtitle and body follow only once the
    // notification is opened. So the title says what the note says, not that there is one.
    function title(n as Dictionary, day as Number) as String {
        var h = Note.str(n["h"]);
        if (h.length() == 0) {
            h = Note.str(n["p"]);
        }
        if (h.length() == 0) {
            h = "new coach note";
        }
        return (day == 0 ? "Today: " : "Tomorrow: ") + h;
    }

    // Plan, then the reason; a note without either still says something.
    function text(n as Dictionary) as String {
        var p = Note.str(n["p"]);
        var b = Note.str(n["b"]);
        if (p.length() > 0) {
            return b.length() > 0 ? p + "\n" + b : p;
        }
        return b.length() > 0 ? b : "Open Coach Glance for the week.";
    }

    function enabled() as Boolean {
        return Application.Properties.getValue("notify") != false;
    }

    function signed(n as Number) as String {
        return n > 0 ? "+" + n : n.toString();
    }
}
