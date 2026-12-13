import Toybox.Background;
import Toybox.Lang;
import Toybox.System;

// Every refreshMin minutes (default 30): fetch, publish, maybe notify, and tell the app.
(:background)
class RefreshService extends System.ServiceDelegate {
    private var _fetcher as Fetcher?;

    function initialize() {
        ServiceDelegate.initialize();
    }

    function onTemporalEvent() as Void {
        _fetcher = new Fetcher(method(:onDone));
        (_fetcher as Fetcher).start();
    }

    function onDone(ok as Boolean, msg as String) as Void {
        if (ok) {
            Publish.after(true);
        }
        Background.exit(msg);
    }
}
