import Toybox.Application;
import Toybox.Audio;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

// Records one note as Ogg Opus 16 kHz mono and writes it to the Queue in parts of the
// `partKb` setting while recording, so memory holds at most one part. A pause ends the capture, so the
// microphone is off; resuming starts another one, and OggJoiner makes one recording of them. A
// paused note outlives the app: suspend() on exit, restore() on the next start.
class Recorder {
    private var _buf as ByteArray = []b;
    private var _partBytes as Number = 16384;
    private var _startedAt as Number = 0;
    private var _doneMs as Number = 0;  // recorded before the last pause
    private var _recording as Boolean = false;  // from START until saved or discarded, pauses included
    private var _pausing as Boolean = false;  // the capture was stopped, its last data is on the way
    private var _paused as Boolean = false;
    private var _saving as Boolean = false;  // save as soon as that data is here
    private var _stored as Boolean = false;  // paused, and the Queue holds all of it (suspend)
    private var _ogg as OggJoiner = new OggJoiner();
    private var _timer as Timer.Timer = new Timer.Timer();
    private var _onFinished as Method(error as String?) as Void;
    private var _error as String? = null;
    // The id of the recording in progress, or of the last one once finished.
    var lastId as String? = null;

    function initialize(onFinished as Method(error as String?) as Void) {
        _onFinished = onFinished;
    }

    // Only the API check; the format is checked when recording starts, so the main screen never
    // depends on the microphone.
    static function supported() as Boolean {
        return (Toybox has :Audio) && (Audio has :Capture);
    }

    static function format() as Audio.AudioFormat {
        return {:containerFormat => Audio.CONTAINER_OGG, :codec => Audio.CODEC_OPUS,
            :frequency => Audio.FREQ_16_KHZ, :channels => Audio.CHANNEL_MONO};
    }

    function isRecording() as Boolean {
        return _recording;
    }

    function isPaused() as Boolean {
        return _recording && (_pausing || _paused);
    }

    // Recorded time, without the pauses.
    function elapsedS() as Number {
        return _recording ? elapsedMs() / 1000 : 0;
    }

    private function elapsedMs() as Number {
        return _doneMs + (_pausing || _paused ? 0 : System.getTimer() - _startedAt);
    }

    function start() as String? {
        if (_recording) { return null; }
        if (!supported() || !Audio.Capture.isFormatSupported(Recorder.format())) { return "no Opus recording"; }
        reset();
        var err = prepare();
        if (err != null) { return err; }
        var now = Time.now().value();
        lastId = now.format("%d") + "-" + (Math.rand() % 100000).format("%05d");
        Queue.begin(lastId as String, now);
        _recording = true;
        capture();
        return null;
    }

    private function reset() as Void {
        var kb = Application.Properties.getValue("partKb") as Number;
        _partBytes = (kb < 1 ? 1 : kb > 32 ? 32 : kb) * 1024 - 64;
        _buf = []b;
        _error = null;
        _ogg = new OggJoiner();
        _doneMs = 0;
        _pausing = false;
        _paused = false;
        _saving = false;
        _stored = false;
    }

    // App exit while paused: the note stays on the watch, paused, until restore(). A note already
    // being saved, or one that no longer fits into the storage, is finished instead.
    function suspend() as Void {
        if (!isPaused() || _saving) {
            abort();
            return;
        }
        if (!_stored) {
            try {
                if (_buf.size() > 0) { Queue.addPart(_buf); }
                _buf = []b;
                _stored = Queue.suspendCurrent(_doneMs, _ogg.state(), _ogg.held());
            } catch (e) {
                _stored = false;
            }
            if (!_stored) {
                abort();
                return;
            }
        }
        _recording = false;  // data still on its way comes too late
    }

    // App start: takes up a note that was paused when the app closed, still paused. The microphone
    // stays untouched until resume(). False when there is none.
    function restore() as Boolean {
        var cur = Queue.suspended();
        if (_recording || cur == null) { return false; }
        reset();
        var held = Application.Storage.getValue(Queue.heldKey(cur["id"] as String)) as ByteArray?;
        _ogg.restore(cur["ogg"] as Dictionary, held == null ? []b : held);
        _doneMs = cur["ms"] as Number;
        lastId = cur["id"] as String;
        _recording = true;
        _paused = true;
        _stored = true;
        return true;
    }

    // Not asked while paused: after restore() the capture was never set up.
    private function capturing() as Boolean {
        return !_paused && Audio.Capture.getState() == Audio.Capture.CAPTURE_CAPTURING;
    }

    private function prepare() as String? {
        var filters = Audio.Capture.getSupportedFilters().indexOf(Audio.Capture.FILTER_NREC) >= 0
            ? [Audio.Capture.FILTER_NREC] : [];
        try {
            Audio.Capture.initializeAudioCapture(self, {:format => format(), :windowSize => 4096,
                :windowFilledBehavior => Audio.Capture.WINDOW_FILLED_CONTINUE,
                :filters => filters as Array<Audio.Capture.Filter>});
        } catch (e) {
            return "mic: " + e.getErrorMessage();
        }
        return null;
    }

    private function capture() as Void {
        Audio.Capture.start();
        _startedAt = System.getTimer();
        var maxMin = Application.Properties.getValue("maxMin") as Number;
        var left = (maxMin < 1 ? 1 : maxMin) * 60000 - _doneMs;
        _timer.start(method(:stop), left < 1000 ? 1000 : left, false);
    }

    function pause() as Void {
        if (!_recording || isPaused()) { return; }
        _timer.stop();
        _doneMs = elapsedMs();
        _pausing = true;
        if (Audio.Capture.getState() == Audio.Capture.CAPTURE_CAPTURING) {
            Audio.Capture.stop();  // the rest arrives through onData, then onComplete
        } else {
            pauseDone();
        }
    }

    private function pauseDone() as Void {
        _pausing = false;
        _paused = true;
    }

    // Goes on with the same note. The error, if any, leaves it paused.
    function resume() as String? {
        if (!_recording || !_paused) { return null; }
        _ogg.nextPiece();
        var err = prepare();
        if (err != null) { return err; }
        unstore();
        _paused = false;
        capture();
        return null;
    }

    private function unstore() as Void {
        if (_stored) { Queue.clearSuspension(); }
        _stored = false;
    }

    function stop() as Void {
        _timer.stop();
        if (_pausing && !_saving) {
            _saving = true;  // onComplete saves; a second press does not wait for it
            return;
        }
        if (capturing()) {
            Audio.Capture.stop();  // flushes the rest through onData, then onComplete
        } else {
            complete();
        }
    }

    // App exit while recording: keep what has arrived, without waiting for onComplete.
    function abort() as Void {
        if (!_recording) { return; }
        _timer.stop();
        if (capturing()) { Audio.Capture.stop(); }
        complete();
    }

    // BACK, confirmed: stop capturing and drop everything this recording wrote. The recorder
    // stops listening first, so a late onData or onComplete changes nothing.
    function discard() as Void {
        if (!_recording) { return; }
        _timer.stop();
        _recording = false;
        _buf = []b;
        if (capturing()) { Audio.Capture.stop(); }
        _stored = false;
        Queue.discardCurrent();
        _onFinished.invoke("discarded");
    }

    // ---- Audio.Capture.Callbacks ----

    function onData(audioData as ByteArray) as Void {
        if (!_recording) { return; }
        _buf.addAll(_ogg.feed(audioData));
        while (_buf.size() >= _partBytes && _error == null) {
            flush(_buf.slice(0, _partBytes));
            _buf = _buf.slice(_partBytes, null);
        }
    }

    function onError(error as Audio.Capture.Error) as Void {
        _error = "mic error " + error;
        complete();
    }

    function onComplete() as Void {
        if (_pausing && !_saving) {
            pauseDone();
            return;
        }
        complete();
    }

    private function flush(bytes as ByteArray) as Void {
        try {
            Queue.addPart(bytes);
        } catch (e) {
            _error = "watch storage full";
            stop();
        }
    }

    private function complete() as Void {
        if (!_recording) { return; }
        unstore();  // first, so the held page is not in the storage twice
        _buf.addAll(_ogg.end());
        if (_buf.size() > 0 && _error == null) { flush(_buf); }
        _buf = []b;
        var seconds = elapsedS();
        _recording = false;
        Queue.finish(seconds);
        _onFinished.invoke(_error);
    }
}
