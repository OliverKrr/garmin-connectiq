import Toybox.Application;
import Toybox.Background;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// Voice Notes: START records a note, START again stops it, and the note uploads to the server
// set in the app settings, through the phone or over LTE. Notes that cannot go up wait in the
// watch's storage and are retried in the background.
(:background, :glance)
class NotesApp extends Application.AppBase {
    private var _notes as Notes?;
    // {"to" => "<space>"} from another app's Intent (Coach Glance's "talk to coach").
    private var _to as String? = null;
    private var _start as Timer.Timer?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (state != null && state["to"] instanceof String) {
            _to = state["to"] as String;
        }
    }

    function onStop(state as Dictionary?) as Void {
        if (_notes != null) {
            (_notes as Notes).close();
            scheduleRetry();
            // Last, so nothing sets it again: the stamp keeps the background service out.
            Queue.markForeground(false);
        }
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        // A note the app did not get to finish (killed while recording) joins the queue.
        Queue.salvage();
        if (Background has :registerForActivityCompletedEvent) {
            Background.registerForActivityCompletedEvent();
        }
        Queue.markForeground(true);
        var notes = new Notes();
        _notes = notes;
        if (_to != null && Recorder.supported()) {
            notes.target = _to;
            var t = new Timer.Timer();
            _start = t;
            t.start(method(:startAddressed), 400, false);
        }
        return [new NotesView(notes), new NotesDelegate(notes)];
    }

    function startAddressed() as Void {
        if (_start != null) { (_start as Timer.Timer).stop(); }  // frees its place among the three timers
        _start = null;  // held only so the one-shot timer is not collected before it fires
        if (_notes == null) { return; }
        var notes = _notes as Notes;
        if (!notes.recorder.isRecording()) {
            notes.toggle();
        } else if (notes.recorder.isPaused()) {
            // A note left paused comes first; the target stays for the next recording.
            notes.status = "save or discard first";
            WatchUi.requestUpdate();
        }
    }

    (:glance)
    function getGlanceView() as [WatchUi.GlanceView] or [WatchUi.GlanceView, WatchUi.GlanceViewDelegate] or Null {
        return [new NotesGlance()];
    }

    function getServiceDelegate() as [System.ServiceDelegate] {
        return [new UploadService()];
    }

    // Runs in whichever process is up when the background exits: the app or, in Glance Launch
    // Mode, the glance. Both redraw from Storage, which the background has just changed.
    function onBackgroundData(data as Application.PersistableType) as Void {
        if (_notes != null && data instanceof String) {
            (_notes as Notes).status = "bg: " + data;
        }
        WatchUi.requestUpdate();
    }

    function onSettingsChanged() as Void {
        if (_notes != null) { (_notes as Notes).upload(); }
        scheduleRetry();  // retryMin may have changed on the phone
    }

    // A temporal event every retryMin minutes while notes wait, none once the queue is empty.
    static function scheduleRetry() as Void {
        if (Queue.count() > 0) {
            Background.registerForTemporalEvent(new Time.Duration(Queue.retrySeconds()));
        } else {
            Background.deleteTemporalEvent();
        }
    }
}
