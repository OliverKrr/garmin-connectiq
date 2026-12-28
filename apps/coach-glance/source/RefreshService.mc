import Toybox.Activity;
import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;

// Wakes every refreshMin minutes (default 30) and asks Due whether anything is worth a request; most
// times nothing is. After a fetch: publish, maybe notify, and tell the app.
(:background)
class RefreshService extends System.ServiceDelegate {
    private var _fetcher as Fetcher?;

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        var now = Time.now().value();
        var what = Refusal.waiting(now) != 0 ? Due.NONE
            : Due.background(Feed.load(), now, System.getClockTime().hour, Due.lastActivity(), CoachApp.refreshSeconds());
        if (what == Due.NONE) {
            Background.exit(null);
            return;
        }
        _fetcher = new Fetcher(method(:onDone));
        (_fetcher as Fetcher).start(what);
    }

    // The activity still has to reach Intervals.icu: only note the time, a later wake-up fetches.
    function onActivityCompleted(activity as {:sport as Activity.Sport, :subSport as Activity.SubSport}) as Void {
        Application.Storage.setValue(Due.ACTIVITY_KEY, Time.now().value());
        Background.exit(null);
    }

    function onDone(ok as Boolean, msg as String) as Void {
        if (ok) {
            Publish.after(true);
        }
        Background.exit(msg);
    }
}
