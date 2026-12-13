import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// UP/DOWN (or swipes) step through the pages. START or a tap opens the whole note on a note page
// and the menu elsewhere; MENU (hold UP) always opens the menu.
class CoachDelegate extends WatchUi.BehaviorDelegate {
    private var _view as CoachView;

    function initialize(view as CoachView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        _view.step(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.step(-1);
        return true;
    }

    function onSelect() as Boolean {
        var n = _view.noteOnScreen();
        if (n == null) {
            return onMenu();
        }
        var reader = new NoteReader(n[0] as String, n[1] as Dictionary);
        WatchUi.pushView(reader, new NoteReaderDelegate(reader), WatchUi.SLIDE_LEFT);
        return true;
    }

    function onMenu() as Boolean {
        var menu = new WatchUi.Menu2({:title => "Coach"});
        if (Talk.available()) {
            menu.addItem(new WatchUi.MenuItem("Talk to coach", "voice note", :talk, null));
        }
        menu.addItem(new WatchUi.MenuItem("Refresh", "from Intervals.icu", :refresh, null));
        WatchUi.pushView(menu, new CoachMenuDelegate(_view), WatchUi.SLIDE_UP);
        return true;
    }
}

class CoachMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _view as CoachView;

    function initialize(view as CoachView) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        if (item.getId() == :talk) {
            Talk.open();
        } else {
            _view.refresh();
        }
    }
}

// "Talk to coach" hands over to the Voice Notes app (https://github.com/OliverKrr/garmin-connectiq,
// apps/voice-notes): it opens straight into a recording addressed to the coach. No second
// recorder lives here.
module Talk {
    // Voice Notes' public and beta listings.
    const APPS = [
        "manifest-id://aeb19bae-1a45-4365-a179-894b270ce1c0",
        "manifest-id://6f24c8c7-145a-459e-a73e-51ec818ff8f0"
    ];

    function target() as String? {
        if (!(System has :isAppInstalled)) {
            return null;
        }
        for (var i = 0; i < APPS.size(); i++) {
            if (System.isAppInstalled(APPS[i])) {
                return APPS[i];
            }
        }
        return null;
    }

    function available() as Boolean {
        return target() != null;
    }

    function open() as Void {
        var t = target();
        if (t != null) {
            System.exitTo(new System.Intent(t, {"to" => "coach"}));
        }
    }
}
