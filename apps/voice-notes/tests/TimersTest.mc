import Toybox.Lang;
import Toybox.Test;
import Toybox.Timer;

// A watch runs three timers and ends an app that starts a fourth; no catch helps. Until 1.3.3 a
// recording begun within 1.5 s of the app's start did that, which "Talk to coach" always does.
// The test runner holds one of the three, which stands for the discard question's.
// No microphone here: in a simulator without one, a capture ends the simulator.
class TimersProbe {
    function nothing() as Void {
    }
}

(:test)
function timers_recordingRightAfterTheStart(logger as Test.Logger) as Boolean {
    Suspended.clean();
    Queue.setTrace(null);
    var notes = new Notes();  // waits for its first upload
    var limit = new Timer.Timer();  // stands for the recorder's length limit
    limit.start(new TimersProbe().method(:nothing), 60000, false);
    notes.target = "coach";
    notes.onStarted();
    limit.stop();
    notes.close();
    return "coach".equals(notes.recTarget);
}
