import Toybox.Lang;
import Toybox.Graphics;
import Toybox.System;
import Toybox.WatchUi;
import Toybox.Time;

// Idle screen: live HR and watch temperature, the last session and the 7-day totals.
// START begins a session, DOWN opens the history, MENU (hold UP) the settings, BACK exits.
class StartView extends WatchUi.View {
    private var _c as SessionController;
    private var _last as String = "";
    private var _week as String = "";

    function initialize(c as SessionController) {
        View.initialize();
        _c = c;
    }

    function onShow() as Void {
        var list = History.load();
        _last = list.size() > 0 ? lastLine(list[0]) : "No sessions yet";
        var t = History.totalsSince(list, Time.now().value() - 7 * 86400);
        _week = "7 days: " + t[0] + "x, " + t[1] + (t[1] == 1 ? " round, " : " rounds, ") + Fmt.minutes(t[2]);
    }

    // Venu, vivoactive and Approach have no UP to hold; a long press on the screen opens the settings there.
    private function noUpKey() as Boolean {
        return (System.getDeviceSettings().inputButtons & System.BUTTON_INPUT_UP) == 0;
    }

    private function lastLine(e as Array) as String {
        var rounds = (e[History.S_ROUNDS] as Array).size();
        return "Last: " + Theme.date(e[History.S_START] as Number) + ", " + rounds + (rounds == 1 ? " round" : " rounds");
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        dc.setColor(Theme.FG, Theme.BG);
        dc.clear();
        // START button hint at about 2 o'clock, where the fēnix/Enduro START key sits.
        dc.setPenWidth(w * 4 / 100);
        dc.setColor(Theme.GO, Theme.BG);
        dc.drawArc(cx, h / 2, w / 2 - w * 2 / 100 - 1, Graphics.ARC_CLOCKWISE, 40, 20);
        dc.setPenWidth(1);

        Theme.text(dc, cx, h * 20 / 100, Graphics.FONT_MEDIUM, "SAUNA", Theme.HEAT, Graphics.TEXT_JUSTIFY_CENTER);
        var hr = _c.hr();
        Theme.text(dc, cx - w * 4 / 100, h * 40 / 100, Graphics.FONT_NUMBER_MEDIUM, hr != null ? hr.format("%d") : "--",
            Theme.zoneColor(hr), Graphics.TEXT_JUSTIFY_RIGHT);
        var temp = _c.temp();
        var limit = Config.tempLimit();
        var warn = Config.tempWarn();
        var tc = (temp != null && limit > 0 && temp >= limit) ? Theme.WARN
               : ((temp != null && warn > 0 && temp >= warn) ? Theme.CAUTION : Theme.FG);
        Theme.text(dc, cx + w * 4 / 100, h * 40 / 100, Graphics.FONT_LARGE, temp != null ? temp.format("%.0f") + "°" : "--°",
            tc, Graphics.TEXT_JUSTIFY_LEFT);
        Theme.text(dc, cx - w * 4 / 100, h * 51 / 100, Graphics.FONT_XTINY, "bpm", Theme.DIM, Graphics.TEXT_JUSTIFY_RIGHT);
        Theme.text(dc, cx + w * 4 / 100, h * 51 / 100, Graphics.FONT_XTINY, "watch", Theme.DIM, Graphics.TEXT_JUSTIFY_LEFT);

        Theme.text(dc, cx, h * 63 / 100, Graphics.FONT_XTINY, _last, Theme.FG, Graphics.TEXT_JUSTIFY_CENTER);
        Theme.text(dc, cx, h * 71 / 100, Graphics.FONT_XTINY, _week, Theme.DIM, Graphics.TEXT_JUSTIFY_CENTER);
        Theme.text(dc, cx, h * 84 / 100, Graphics.FONT_XTINY, noUpKey() ? "History ^  Settings: hold" : "History v  Settings: hold UP", Theme.DIM, Graphics.TEXT_JUSTIFY_CENTER);
    }
}

class StartDelegate extends WatchUi.BehaviorDelegate {
    private var _c as SessionController;

    function initialize(c as SessionController) {
        BehaviorDelegate.initialize();
        _c = c;
    }

    // START is handled as a key, not as onSelect: on a touch screen the select behaviour also
    // fires for every tap, before onTap, so a wet finger would start a session (seen in the
    // simulator, 2026-12-19).
    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        if (evt.getKey() != WatchUi.KEY_ENTER) {
            return false;
        }
        _c.start();
        var v = new SessionView(_c);
        WatchUi.switchToView(v, new SessionDelegate(_c, v), WatchUi.SLIDE_IMMEDIATE);
        return true;
    }

    function onNextPage() as Boolean {
        HistoryMenu.push();
        return true;
    }

    function onMenu() as Boolean {
        SettingsMenu.push(_c);
        return true;
    }

    // Two-button watches (Venu 4, Venu X1, vivoactive 6) have no MENU key: a long press opens the
    // settings. Only here, not during a session, where START, Settings does it and touch stays ignored.
    function onHold(evt as WatchUi.ClickEvent) as Boolean {
        return onMenu();
    }

    // Wet fingers in the sauna: the screen ignores taps.
    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        return true;
    }
}
