import Toybox.Application;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

// The foreground state: the recorder, the uploader, the player, the last status line, and which
// screen shows (sel: -1 is the record screen the app always starts on, 0.. the notes, newest first).
class Notes {
    var recorder as Recorder;
    var uploader as Uploader;
    var player as Player;
    var status as String = "";
    var sel as Number = -1;
    // A "Discard recording?" question is open: the recording goes on, but a note the length
    // limit finishes meanwhile waits for the answer instead of uploading.
    var confirming as Boolean = false;
    // Set when another app handed over with {"to" => "coach"}: the next recording goes to that
    // space's inbox. recTarget names the target of the recording running now.
    var target as String? = null;
    var recTarget as String? = null;
    private var _closing as Boolean = false;  // the app is leaving: start no upload
    // A watch runs three timers at most and ends the app at the fourth. Recording needs the
    // recorder's, _tick and, after a discard question, _unanswered: _boot has to rest meanwhile.
    private var _tick as Timer.Timer = new Timer.Timer();
    private var _ticks as Number = 0;
    private var _boot as Timer.Timer = new Timer.Timer();
    private var _unanswered as Timer.Timer = new Timer.Timer();

    function initialize() {
        recorder = new Recorder(method(:onRecorded));
        uploader = new Uploader(method(:onUploaded), method(:onProgress));
        player = new Player(method(:onProgress));
        if (!Recorder.supported()) { status = "no microphone API on this watch"; }
        Queue.prune();
        var trace = Queue.trace();
        var perr = Player.lastError();
        if (perr != null) {
            status = "last playback: " + perr;
            Application.Storage.deleteValue("perr");
        }
        if (trace != null) {
            // The last run died inside a request: report it, and upload only when asked (MENU).
            status = "stopped at " + trace;
            Queue.setTrace(null);
        }
        if (Recorder.supported() && recorder.restore()) {
            status = "";
            var to = (Queue.suspended() as Dictionary)["to"];
            recTarget = to instanceof String ? to : null;
            _tick.start(method(:onTick), 1000, true);
        } else if (trace == null) {
            _boot.start(method(:upload), 1500, false);
        }
    }

    // App exit: a paused note stays paused for the next start, a running recording is saved. What
    // waits then goes up in the background or at the next start: an upload begun here would die
    // with the app.
    function close() as Void {
        _closing = true;
        _tick.stop();
        _boot.stop();
        _unanswered.stop();
        player.stop();
        if (recorder.isPaused()) { recorder.suspend(); } else { recorder.abort(); }
    }

    // All notes, newest first.
    function list() as Array<Dictionary> {
        var q = Queue.notes();
        var out = [] as Array<Dictionary>;
        for (var i = q.size() - 1; i >= 0; i--) { out.add(q[i]); }
        return out;
    }

    function selected() as Dictionary? {
        var l = list();
        return sel >= 0 && sel < l.size() ? l[sel] : null;
    }

    // DOWN (+1) and UP (-1) between the record screen and the notes; playback stops on a move.
    function move(step as Number) as Void {
        if (recorder.isRecording()) { return; }
        var next = sel + step;
        var last = list().size() - 1;
        if (next < -1) { next = -1; }
        if (next > last) { next = last; }
        if (next != sel) {
            player.stop();
            sel = next;
            WatchUi.requestUpdate();
        }
    }

    function home() as Void {
        player.stop();
        sel = -1;
        WatchUi.requestUpdate();
    }

    function toggle() as Void {
        if (recorder.isRecording()) {
            recorder.stop();
            return;
        }
        var err = recorder.start();
        if (err != null) {
            status = err;
        } else {
            onStarted();
        }
        WatchUi.requestUpdate();
    }

    // The recorder runs, its timer included. Apart from toggle() so the test needs no microphone.
    function onStarted() as Void {
        _boot.stop();  // the upload follows the recording
        status = "";
        recTarget = target;
        target = null;
        if (recTarget != null) { Queue.tagCurrent(recTarget as String); }
        _tick.start(method(:onTick), 1000, true);
    }

    // UP, a swipe down or the orange cue while recording. The short vibration tells an unintended
    // press from a wanted one without a look at the watch.
    function togglePause() as Void {
        if (!recorder.isRecording()) { return; }
        if (recorder.isPaused()) {
            var err = recorder.resume();
            status = err != null ? err : "";
        } else {
            recorder.pause();
        }
        if (Attention has :vibrate) { Attention.vibrate([new Attention.VibeProfile(50, 150)]); }
        WatchUi.requestUpdate();
    }

    function togglePlay() as Void {
        var note = selected();
        if (note == null) { return; }
        if (player.playingId() != null && (player.playingId() as String).equals(note["id"] as String)) {
            player.stop();
        } else {
            player.play(note);
        }
        WatchUi.requestUpdate();
    }

    function deleteSelected() as Void {
        var note = selected();
        if (note == null) { return; }
        player.stop();
        Queue.remove(note["id"] as String);
        NotesApp.scheduleRetry();
        var last = list().size() - 1;
        if (sel > last) { sel = last; }
        status = "note deleted";
        WatchUi.requestUpdate();
    }

    function upload() as Void {
        Queue.markForeground(true);
        if (recorder.isRecording() || uploader.isBusy() || Queue.count() == 0) { return; }
        status = "uploading";
        uploader.start();
        WatchUi.requestUpdate();
    }

    // Every second while recording. The stamp holds for an hour, so once a minute is enough: each
    // one is a write to the watch's storage.
    function onTick() as Void {
        _ticks++;
        if (_ticks % 60 == 0) { Queue.markForeground(true); }
        WatchUi.requestUpdate();
    }

    function onRecorded(error as String?) as Void {
        _tick.stop();
        status = error != null ? error : (recTarget != null ? "saved for " + recTarget : "saved");
        recTarget = null;
        System.println("recorded: " + status + ", waiting " + Queue.count());
        NotesApp.scheduleRetry();
        if (!confirming && !_closing) { upload(); }
        WatchUi.requestUpdate();
    }

    // DOWN or the red X, and BACK unless paused: ask first; the recording keeps running meanwhile.
    function askDiscard() as Void {
        if (!recorder.isRecording() || confirming) { return; }
        confirming = true;
        WatchUi.pushView(new WatchUi.Confirmation("Discard recording?"),
            new DiscardDelegate(self), WatchUi.SLIDE_LEFT);
    }

    // The main screen is back. BACK closes the question without an answer, and that means no; the
    // moment's wait lets a real answer come first.
    function onShown() as Void {
        if (confirming) { _unanswered.start(method(:onUnanswered), 300, false); }
    }

    function onUnanswered() as Void {
        if (confirming) { answerDiscard(false); }
    }

    function answerDiscard(yes as Boolean) as Void {
        confirming = false;
        _unanswered.stop();
        if (yes) {
            if (recorder.isRecording()) {
                recorder.discard();
            } else if (recorder.lastId != null) {
                // The length limit finished it while the question was open.
                status = Queue.removeUnsent(recorder.lastId as String) ? "discarded" : "already uploading";
                NotesApp.scheduleRetry();
            }
        } else if (!recorder.isRecording()) {
            upload();
        }
        WatchUi.requestUpdate();
    }

    function onProgress() as Void {
        WatchUi.requestUpdate();
    }

    function onUploaded(result as String) as Void {
        System.println("upload: " + result);
        status = result;
        NotesApp.scheduleRetry();
        var last = list().size() - 1;  // cleanup may have removed notes
        if (sel > last) { sel = last; }
        WatchUi.requestUpdate();
    }
}

class NotesView extends WatchUi.View {
    private var _n as Notes;

    function initialize(n as Notes) {
        View.initialize();
        _n = n;
    }

    function onShow() as Void {
        _n.onShown();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var note = _n.selected();
        if (note == null) {
            drawRecord(dc);
        } else {
            drawNote(dc, note);
        }
    }

    private function drawRecord(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var rec = _n.recorder.isRecording();
        var paused = _n.recorder.isPaused();
        dc.setColor(rec && !paused ? Graphics.COLOR_RED : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(w / 2, h * 40 / 100, h / 6);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (rec) {
            var s = _n.recorder.elapsedS();
            dc.drawText(w / 2, h * 40 / 100, Graphics.FONT_MEDIUM, (s / 60) + ":" + (s % 60).format("%02d"),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            // Clear of the red X at BACK, which sits beside the gap between these two lines.
            var top = paused ? (_n.status.length() > 0 ? _n.status : "paused") : "";
            // A message takes the whole line: with the target behind it, it would not fit.
            if (_n.recTarget != null && (!paused || _n.status.length() == 0)) { top += (paused ? ", for " : "for ") + _n.recTarget; }
            if (top.length() > 0) {
                dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
                dc.drawText(w / 2, h * 12 / 100, Graphics.FONT_XTINY, top, Graphics.TEXT_JUSTIFY_CENTER);
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            }
            dc.drawText(w / 2, h * 62 / 100, Graphics.FONT_XTINY, "START: save", Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(w / 2, h * 71 / 100, Graphics.FONT_XTINY,
                (Markers.hasDown() ? "UP: " : "tap left: ") + (paused ? "resume" : "pause"), Graphics.TEXT_JUSTIFY_CENTER);
            var down = Markers.hasDown();
            dc.drawText(w / 2, h * 80 / 100, Graphics.FONT_XTINY,
                paused ? (down ? "DOWN: discard" : "swipe up: discard") : (down ? "BACK, DOWN: discard" : "BACK: discard"),
                Graphics.TEXT_JUSTIFY_CENTER);
            if (paused) {
                dc.drawText(w / 2, h * 89 / 100, Graphics.FONT_XTINY, "BACK: leave", Graphics.TEXT_JUSTIFY_CENTER);
            }
            Markers.draw(dc, paused);
            return;
        }
        dc.drawText(w / 2, h * 40 / 100, Graphics.FONT_SMALL, "REC",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(w / 2, h * 12 / 100, Graphics.FONT_XTINY, "START to record", Graphics.TEXT_JUSTIFY_CENTER);
        var q = Queue.count();
        var all = Queue.notes().size();
        var head = headline(q, all);
        dc.drawText(w / 2, h * 62 / 100, Graphics.FONT_SMALL, head, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        if (!_n.status.equals(head)) {
            dc.drawText(w / 2, h * 75 / 100, Graphics.FONT_XTINY, _n.status, Graphics.TEXT_JUSTIFY_CENTER);
        }
        if (all > 0) {
            dc.drawText(w / 2, h * 85 / 100, Graphics.FONT_XTINY,
                (Markers.hasDown() ? "DOWN: " : "swipe up: ") + all + (all == 1 ? " note" : " notes"),
                Graphics.TEXT_JUSTIFY_CENTER);
        }
        if (!Markers.hasDown()) {
            // No MENU key on two-button watches: say how to reach the menu, at the bottom edge.
            dc.drawText(w / 2, h * 92 / 100, Graphics.FONT_XTINY, "hold: menu", Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    // The line under the record button. Without any note, "all uploaded" would claim an upload that never was.
    static function headline(waiting as Number, all as Number) as String {
        if (waiting > 0) { return waiting + " waiting"; }
        return all > 0 ? "all uploaded" : "no notes yet";
    }

    private function drawNote(dc as Graphics.Dc, note as Dictionary) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var total = Queue.notes().size();
        var t = Gregorian.info(new Time.Moment(note["rec"] as Number), Time.FORMAT_SHORT);
        var when = t.day.format("%02d") + "." + (t.month as Number).format("%02d") + ". "
            + t.hour.format("%02d") + ":" + t.min.format("%02d");
        var dur = note["dur"] as Number;
        var playing = _n.player.playingId() != null && (_n.player.playingId() as String).equals(note["id"] as String);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 12 / 100, Graphics.FONT_XTINY, (_n.sel + 1) + " / " + total, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 21 / 100, Graphics.FONT_SMALL, when, Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(playing ? Graphics.COLOR_GREEN : Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(w / 2, h * 50 / 100, h / 7);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (playing) {
            dc.fillRectangle(w / 2 - h / 24, h * 50 / 100 - h / 24, h / 12, h / 12);
        } else {
            var cx = w / 2 + h / 60;
            var cy = h * 50 / 100;
            var s = h / 18;
            dc.fillPolygon([[cx - s, cy - s], [cx - s, cy + s], [cx + s, cy]]);
        }
        dc.drawText(w / 2, h * 67 / 100, Graphics.FONT_SMALL,
            (dur / 60) + ":" + (dur % 60).format("%02d") + "  " + Queue.kb(note) + " KB", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Queue.isUploaded(note) ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
        var line = _n.player.error != null ? _n.player.error as String : (Queue.isUploaded(note) ? "uploaded" : "waiting");
        dc.drawText(w / 2, h * 79 / 100, Graphics.FONT_XTINY, line, Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class NotesDelegate extends WatchUi.BehaviorDelegate {
    private var _n as Notes;

    function initialize(n as Notes) {
        BehaviorDelegate.initialize();
        _n = n;
    }

    // START: record or stop on the record screen, play or stop on a note. Handled as a key, not as
    // onSelect: on a touch screen the select behaviour also fires for every tap, before onTap, so an
    // onSelect here turned a tap on the red X into "stop and save" (seen in the simulator,
    // 2026-12-19).
    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        if (evt.getKey() == WatchUi.KEY_ENTER) {
            return start();
        }
        return false;
    }

    function start() as Boolean {
        if (_n.sel < 0) { _n.toggle(); } else { _n.togglePlay(); }
        return true;
    }

    // DOWN: asks to discard while recording or paused, otherwise the next note.
    function onNextPage() as Boolean {
        if (_n.recorder.isRecording()) {
            _n.askDiscard();
            return true;
        }
        _n.move(1);
        return true;
    }

    // UP: pause or resume while recording, otherwise the newer note.
    function onPreviousPage() as Boolean {
        if (_n.recorder.isRecording()) {
            _n.togglePause();
            return true;
        }
        _n.move(-1);
        return true;
    }

    // BACK while recording asks to discard the note; on a note it returns to the record screen.
    // While paused it leaves the app like on the idle screen: onStop keeps the note paused.
    function onBack() as Boolean {
        if (_n.recorder.isPaused()) { return false; }
        if (_n.recorder.isRecording()) {
            _n.askDiscard();
            return true;
        }
        if (_n.sel >= 0) {
            _n.home();
            return true;
        }
        return false;
    }

    // While recording, a tap on the green check saves, one on the red X asks to discard and one on
    // the orange cue pauses or resumes; while paused, one on the grey arrow leaves the app. Other taps
    // do nothing. Otherwise a tap does what START does.
    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        if (!_n.recorder.isRecording()) { return start(); }
        var xy = evt.getCoordinates();
        var s = System.getDeviceSettings();
        var which = Markers.hit(xy[0], xy[1], s.screenWidth, s.screenHeight,
            _n.recorder.isPaused());
        if (which == Markers.SAVE) {
            _n.recorder.stop();
        } else if (which == Markers.DISCARD) {
            _n.askDiscard();
        } else if (which == Markers.PAUSE) {
            _n.togglePause();
        } else if (which == Markers.LEAVE) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }

    // Two-button watches have no MENU key: a long press on the screen opens the same menu, and so
    // does a swipe left (free on every watch: swipe right is BACK, up/down step through notes).
    function onHold(evt as WatchUi.ClickEvent) as Boolean {
        return onMenu();
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        if (evt.getDirection() == WatchUi.SWIPE_LEFT) { return onMenu(); }
        return false;
    }

    function onMenu() as Boolean {
        if (_n.recorder.isRecording()) { return true; }
        if (_n.sel >= 0) {
            WatchUi.pushView(new WatchUi.Confirmation("Delete this note?"),
                new DeleteNoteDelegate(_n), WatchUi.SLIDE_LEFT);
            return true;
        }
        var m = new WatchUi.Menu2({:title => "Voice Notes"});
        m.addItem(new WatchUi.MenuItem("Upload now", Queue.count() + " waiting", :upload, null));
        m.addItem(new WatchUi.MenuItem("Delete waiting", "notes not uploaded yet", :clear, null));
        m.addItem(new WatchUi.MenuItem("Settings", Features.LTE ? "keep, retry, LTE, length" : "keep, retry, length", :settings, null));
        addDebugItems(m);
        WatchUi.pushView(m, new NotesMenuDelegate(_n), WatchUi.SLIDE_UP);
        return true;
    }

    // Debug builds (the simulator has no microphone in the VM): queue a 40 KB test note, and
    // upload forcing the LTE route. Release builds such as the beta .iq have neither.
    (:debug)
    private function addDebugItems(m as WatchUi.Menu2) as Void {
        m.addItem(new WatchUi.MenuItem("Test note", "debug: 40 KB", :testNote, null));
        m.addItem(new WatchUi.MenuItem("Upload via LTE", "debug", :lteUpload, null));
    }

    (:release)
    private function addDebugItems(m as WatchUi.Menu2) as Void {
    }
}

class NotesMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _n as Notes;

    function initialize(n as Notes) {
        Menu2InputDelegate.initialize();
        _n = n;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :upload) {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            _n.upload();
        } else if (id == :settings) {
            Settings.show(_n);
        } else if (id == :clear) {
            WatchUi.pushView(new WatchUi.Confirmation("Delete " + Queue.count() + " waiting notes?"),
                new ClearConfirmDelegate(_n), WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            debugAction(id);
        }
    }

    (:debug)
    private function debugAction(id as Object?) as Void {
        if (id == :testNote) {
            DebugNote.add(40);
            System.println("test note added, waiting " + Queue.count());
            _n.status = "test note added";
        } else if (id == :lteUpload) {
            _n.status = "uploading via LTE";
            _n.uploader.startVia(true);
        }
        WatchUi.requestUpdate();
    }

    (:release)
    private function debugAction(id as Object?) as Void {
    }
}

class ClearConfirmDelegate extends WatchUi.ConfirmationDelegate {
    private var _n as Notes;

    function initialize(n as Notes) {
        ConfirmationDelegate.initialize();
        _n = n;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            Queue.clearPending();
            NotesApp.scheduleRetry();
            _n.status = "deleted";
        }
        WatchUi.popView(WatchUi.SLIDE_DOWN);  // the menu
        return true;
    }
}

class DeleteNoteDelegate extends WatchUi.ConfirmationDelegate {
    private var _n as Notes;

    function initialize(n as Notes) {
        ConfirmationDelegate.initialize();
        _n = n;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) { _n.deleteSelected(); }
        return true;
    }
}

class DiscardDelegate extends WatchUi.ConfirmationDelegate {
    private var _n as Notes;

    function initialize(n as Notes) {
        ConfirmationDelegate.initialize();
        _n = n;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        _n.answerDiscard(response == WatchUi.CONFIRM_YES);
        return true;
    }
}
