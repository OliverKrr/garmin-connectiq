import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Coach Glance: training load from Intervals.icu and the coach's note for today on the watch.
// A background service refreshes every refreshMin minutes; the glance, the pages and a watch-face
// complication all read the same compact feed in Storage.
(:background, :glance)
class CoachApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        schedule(false);
        var view = new CoachView();
        return [view, new CoachDelegate(view)];
    }

    (:glance)
    function getGlanceView() as [WatchUi.GlanceView] or [WatchUi.GlanceView, WatchUi.GlanceViewDelegate] or Null {
        schedule(false);
        return [new CoachGlance()];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new RefreshService()];
    }

    function onBackgroundData(data as Application.PersistableType) as Void {
        WatchUi.requestUpdate();
    }

    function onStorageChanged() as Void {
        WatchUi.requestUpdate();
    }

    function onSettingsChanged() as Void {
        schedule(true);
        WatchUi.requestUpdate();
    }

    // Registers the refresh every refreshMin minutes (min 15), unless it already runs at that rate.
    (:glance)
    static function schedule(force as Boolean) as Void {
        var m = Application.Properties.getValue("refreshMin");
        var mins = m instanceof Number && m >= 15 ? m : 30;
        var current = Background.getTemporalEventRegisteredTime();
        if (!force && current instanceof Time.Duration && current.value() == mins * 60) {
            return;
        }
        try {
            Background.registerForTemporalEvent(new Time.Duration(mins * 60));
        } catch (e) {
        }
    }
}
