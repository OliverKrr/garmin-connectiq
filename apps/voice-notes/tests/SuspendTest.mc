import Toybox.Application;
import Toybox.Lang;
import Toybox.Test;

// Notes that are paused when the app closes: Queue and Recorder against the real Storage. No test
// touches the microphone, so what a resumed capture would add is fed to an OggJoiner directly.
class SuspendProbe {
    var calls as Number = 0;
    var last as String? = null;

    function onFinished(error as String?) as Void {
        calls++;
        last = error;
    }

    function recorder() as Recorder {
        return new Recorder(method(:onFinished));
    }
}

module Suspended {
    const ID = "1-00001";

    function clean() as Void {
        Queue.discardCurrent();
        Queue.remove(ID);
    }

    // The app closed on a paused note: one stored part, the newest page held back.
    function leave(ms as Number) as Void {
        clean();
        Queue.begin(ID, 1);
        Queue.tagCurrent("coach");
        var j = new OggJoiner();
        Queue.addPart(j.feed(OggPages.piece(77, 2)));
        Queue.suspendCurrent(ms, j.state(), j.held());
    }

    function queued() as Dictionary? {
        var q = Queue.notes();
        for (var i = 0; i < q.size(); i++) {
            if ((q[i]["id"] as String).equals(ID)) { return q[i]; }
        }
        return null;
    }

    function bytes(parts as Number) as ByteArray {
        var out = []b;
        for (var p = 0; p < parts; p++) { out.addAll(Queue.part(ID, p) as ByteArray); }
        return out;
    }
}

(:test)
function suspend_joinerGoesOnAfterRestore(logger as Test.Logger) as Boolean {
    var a = new OggJoiner();
    var out = []b;
    OggPages.feed(a, out, OggPages.piece(77, 2), 33);
    var b = new OggJoiner();
    b.restore(a.state(), a.held());
    b.nextPiece();
    OggPages.feed(b, out, OggPages.piece(-5, 2), 200);
    out.addAll(b.end());
    var got = OggPages.list(out);
    logger.debug(got);
    return got.equals("2/0/77/0 0/0/77/1 0/1000/77/2 0/2000/77/3 0/3000/77/4 4/4000/77/5 ");
}

(:test)
function suspend_stateSurvivesStorage(logger as Test.Logger) as Boolean {
    Suspended.leave(65000);
    var cur = Queue.suspended() as Dictionary;
    var j = new OggJoiner();
    j.restore(cur["ogg"] as Dictionary, Application.Storage.getValue(Queue.heldKey(Suspended.ID)) as ByteArray);
    j.nextPiece();
    var out = Suspended.bytes(1);
    OggPages.feed(j, out, OggPages.piece(9, 1), 50);
    out.addAll(j.end());
    var got = OggPages.list(out);
    logger.debug(got);
    Suspended.clean();
    return got.equals("2/0/77/0 0/0/77/1 0/1000/77/2 0/2000/77/3 4/3000/77/4 ");
}

(:test)
function suspend_salvageLeavesAPausedNoteAlone(logger as Test.Logger) as Boolean {
    Suspended.leave(1000);
    Queue.salvage();
    var kept = Queue.suspended() != null && Suspended.queued() == null;
    Queue.clearSuspension();  // resumed, then killed: salvaged as before
    var cleared = Application.Storage.getValue(Queue.heldKey(Suspended.ID)) == null;
    Queue.salvage();
    var saved = Suspended.queued() != null && Queue.suspended() == null;
    Suspended.clean();
    logger.debug("kept " + kept + " cleared " + cleared + " saved " + saved);
    return kept && cleared && saved;
}

(:test)
function suspend_restoredNoteIsPausedAndSavesWhole(logger as Test.Logger) as Boolean {
    Suspended.leave(65000);
    var probe = new SuspendProbe();
    // Opened and left twice without resuming: nothing is added.
    for (var i = 0; i < 2; i++) {
        var r = probe.recorder();
        if (!r.restore() || !r.isPaused() || r.elapsedS() != 65) { return false; }
        r.suspend();
        if (r.isRecording() || Queue.suspended() == null || probe.calls != 0) { return false; }
    }
    var last = probe.recorder();
    last.restore();
    last.stop();
    var note = Suspended.queued();
    if (note == null) { return false; }
    var whole = Suspended.bytes(note["n"] as Number).equals(OggPages.piece(77, 2));
    var ok = whole && note["dur"] == 65 && "coach".equals(note["to"]) && probe.calls == 1 && probe.last == null
        && Application.Storage.getValue(Queue.heldKey(Suspended.ID)) == null && Queue.suspended() == null;
    logger.debug("note " + note + " whole " + whole);
    Suspended.clean();
    return ok;
}

(:test)
function suspend_discardLeavesNothing(logger as Test.Logger) as Boolean {
    Suspended.leave(1000);
    var probe = new SuspendProbe();
    var r = probe.recorder();
    r.restore();
    r.discard();
    return "discarded".equals(probe.last) && Queue.suspended() == null && Suspended.queued() == null
        && Queue.part(Suspended.ID, 0) == null
        && Application.Storage.getValue(Queue.heldKey(Suspended.ID)) == null && !probe.recorder().restore();
}

(:test)
function suspend_oversizedPageIsRefused(logger as Test.Logger) as Boolean {
    Suspended.clean();
    Queue.begin(Suspended.ID, 1);
    var refused = !Queue.suspendCurrent(1000, new OggJoiner().state(), new [Queue.MAX_VALUE + 1]b);
    var ok = refused && Queue.suspended() == null;
    Suspended.clean();
    return ok;
}
