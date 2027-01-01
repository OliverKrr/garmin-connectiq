import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// On the week: UP/DOWN and swipes up/down or left/right move the frame from day to day and to the
// chart (a swipe right on the first day or the chart leaves, as BACK does), START opens what is framed,
// a tap on the strip picks that day, a tap on the picked day or below the strip opens it, and a tap on
// the chart above the strip opens the stats screen. MENU (hold UP) opens the menu, as START does while there is no data yet;
// without any access START opens the sign-in. Two-button watches (Venu 4, vivoactive 6, Approach S72) have
// no MENU key, so a long press on the screen opens the menu too, on every watch.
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

    // START opens the framed day or chart. It is handled as a key, not as onSelect: on a touch screen the
    // select behaviour also fires for every tap, before onTap, so an onSelect here would swallow
    // the tap and its coordinates (seen in the simulator, 2026-12-19).
    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        if (evt.getKey() == WatchUi.KEY_ENTER) {
            return open();
        }
        return false;
    }

    function open() as Boolean {
        if (!_view.hasFeed()) {
            if (!Access.any()) {
                SignInView.open();
                return true;
            }
            return onMenu();
        }
        if (_view.day == CoachView.CHART) {
            Charts.open();
            return true;
        }
        var day = new DayView(_view, _view.day);
        WatchUi.pushView(day, new DayDelegate(day), WatchUi.SLIDE_LEFT);
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        var dir = evt.getDirection();
        if (dir == WatchUi.SWIPE_LEFT) {
            _view.step(1);
            return true;
        }
        if (dir == WatchUi.SWIPE_RIGHT && _view.day > 0) {
            _view.step(-1);
            return true;
        }
        return false;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        var xy = evt.getCoordinates();
        var i = _view.dayAt(xy[0], xy[1]);
        if (i >= 0 && i != _view.day) {
            _view.day = i;
            WatchUi.requestUpdate();
            return true;
        }
        if (i < 0 && _view.aboveStrip(xy[1]) && _view.hasFeed()) {
            Charts.open();
            return true;
        }
        return open();
    }

    function onHold(evt as WatchUi.ClickEvent) as Boolean {
        return onMenu();
    }

    function onMenu() as Boolean {
        var menu = new WatchUi.Menu2({:title => "Coach"});
        if (Talk.available()) {
            menu.addItem(new WatchUi.MenuItem("Talk to coach", "voice note", :talk, null));
        }
        if (_view.hasFeed()) {
            menu.addItem(new WatchUi.MenuItem("Stats", "fitness, load, HRV", :stats, null));
        }
        if (Access.token() != null) {
            menu.addItem(new WatchUi.MenuItem("Refresh", "from Intervals.icu", :refresh, null));
        }
        var refused = Refusal.waiting(Time.now().value());
        if (Access.token() == null) {
            menu.addItem(new WatchUi.MenuItem("Sign in", "with Intervals.icu", :signIn, null));
            menu.addItem(Access.demo() ? new WatchUi.MenuItem("End sample data", null, :noSample, null)
                : new WatchUi.MenuItem("Sample data", "no account needed", :sample, null));
        } else {
            if (refused == 401 || refused == 403) {
                menu.addItem(new WatchUi.MenuItem("Sign in again", "with Intervals.icu", :signIn, null));
            }
            menu.addItem(new WatchUi.MenuItem("Sign out", "ends the access", :signOut, null));
        }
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
        } else if (item.getId() == :stats) {
            Charts.open();
        } else if (item.getId() == :signIn) {
            SignInView.open();
        } else if (item.getId() == :sample) {
            Account.sample(true);
            _view.refresh();
        } else if (item.getId() == :noSample) {
            Account.sample(false);
            WatchUi.requestUpdate();
        } else if (item.getId() == :signOut) {
            WatchUi.pushView(new WatchUi.Confirmation("Sign out?"), new SignOutDelegate(), WatchUi.SLIDE_UP);
        } else {
            _view.refresh();
        }
    }
}

module Charts {
    function open() as Void {
        var v = new StatsView();
        WatchUi.pushView(v, new StatsDelegate(v), WatchUi.SLIDE_UP);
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
