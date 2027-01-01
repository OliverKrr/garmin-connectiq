import Toybox.Lang;
import Toybox.Graphics;
import Toybox.WatchUi;

// One session's summary, paged with UP/DOWN: the heat table (with session HR, the average HR
// rise per round, total time and calories above it), the rest table, then recovery (Body Battery
// before and after, stress before and, in Meditation mode, after, HRV per round). Tables longer than
// SUMMARY_ROWS rounds take several pages. Shown right after Save (index -1) and from the history
// (index >= 0, where MENU offers to delete it).
const SUMMARY_ROWS = 4;

class SummaryView extends WatchUi.View {
    var page as Number = 0;
    // Set when this history entry was deleted; onShow then closes the summary.
    var deleted as Boolean = false;
    // Pages as [table kind, first row].
    var pages as Array<Array<Number>> = [] as Array<Array<Number>>;
    private var _e as Array;

    function initialize(e as Array) {
        View.initialize();
        _e = e;
        var n = (e[History.S_ROUNDS] as Array).size();
        var kinds = [TABLE_HEAT, TABLE_REST, TABLE_HRV];
        for (var k = 0; k < kinds.size(); k++) {
            for (var first = 0; first == 0 || first < n; first += SUMMARY_ROWS) {
                pages.add([kinds[k], first]);
            }
        }
    }

    function onShow() as Void {
        if (deleted) { WatchUi.popView(WatchUi.SLIDE_IMMEDIATE); }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var f = Graphics.FONT_XTINY;
        var center = Graphics.TEXT_JUSTIFY_CENTER;
        dc.setColor(Theme.FG, Theme.BG);
        dc.clear();
        var rows = _e[History.S_ROUNDS] as Array<Array<Number>>;
        var heat = 0;
        var rest = 0;
        var riseSum = 0;
        var riseN = 0;
        for (var i = 0; i < rows.size(); i++) {
            heat += rows[i][History.R_HEAT];
            rest += History.at(rows[i], History.R_COOL);
            var r = History.at(rows[i], History.R_RISE);
            if (r != History.NONE) { riseSum += r; riseN++; }
        }
        var kind = pages[page][0];

        Theme.text(dc, cx, h * 13 / 100, f, Theme.date(_e[History.S_START] as Number), Theme.DIM, center);
        Theme.text(dc, cx, h * 22 / 100, Graphics.FONT_SMALL,
            rows.size() + (rows.size() == 1 ? " round" : " rounds") + ", " + Fmt.minutes(heat) + " heat", Theme.HEAT, center);
        if (kind == TABLE_HEAT) {
            // The session's peak temperature is the top of the table's °C column, so this line
            // carries the average HR rise per round instead.
            Theme.text(dc, cx, h * 30 / 100, f,
                "HR " + Fmt.num(History.at(_e, History.S_MIN)) + "/" + Fmt.num(History.at(_e, History.S_AVG)) + "/" +
                Fmt.num(History.at(_e, History.S_MAX)) + (riseN > 0 ? "  rise +" + (riseSum / riseN) : ""), Theme.FG, center);
            Theme.text(dc, cx, h * 37 / 100, f,
                "total " + Fmt.clock(_e[History.S_TOTAL] as Number) + "   " + Fmt.num(History.at(_e, History.S_KCAL)) + " kcal", Theme.DIM, center);
        } else if (kind == TABLE_REST) {
            Theme.text(dc, cx, h * 30 / 100, f, "REST  " + Fmt.clock(rest), Theme.COOL, center);
            Theme.text(dc, cx, h * 37 / 100, f, "HRR: HR drop in the first minute", Theme.DIM, center);
        } else {
            var bb0 = History.at(_e, History.S_BB0);
            var bb1 = History.at(_e, History.S_BB1);
            Theme.text(dc, cx, h * 30 / 100, f, "Body Battery " + Fmt.num(bb0) + " > " + Fmt.num(bb1), Theme.FG, center);
            var s1 = History.at(_e, History.S_STRESS1);
            Theme.text(dc, cx, h * 37 / 100, f,
                "stress " + Fmt.num(History.at(_e, History.S_STRESS)) + (s1 == History.NONE ? "" : " > " + Fmt.num(s1)), Theme.DIM, center);
        }
        RoundsTable.draw(dc, kind, rows, pages[page][1], h * 44 / 100, SUMMARY_ROWS);
        Theme.text(dc, cx, h * 90 / 100, f, (page + 1) + "/" + pages.size(), Theme.DIM, center);
    }
}

class SummaryDelegate extends WatchUi.BehaviorDelegate {
    private var _v as SummaryView;
    private var _index as Number;

    function initialize(v as SummaryView, index as Number) {
        BehaviorDelegate.initialize();
        _v = v;
        _index = index;
    }

    function onNextPage() as Boolean { return flip(1); }
    function onPreviousPage() as Boolean { return flip(-1); }

    private function flip(d as Number) as Boolean {
        var n = _v.pages.size();
        _v.page = (_v.page + d + n) % n;
        WatchUi.requestUpdate();
        return true;
    }

    // After Save the summary replaced the session view, so BACK returns to the start screen;
    // from the history it just pops.
    function onBack() as Boolean {
        if (_index < 0) {
            var c = getApp().controller;
            WatchUi.switchToView(new StartView(c), new StartDelegate(c), WatchUi.SLIDE_RIGHT);
            return true;
        }
        return false;
    }

    function onSelect() as Boolean {
        return onBack();
    }

    // The way to delete on watches without a MENU key; the confirmation guards it.
    function onHold(evt as WatchUi.ClickEvent) as Boolean {
        return onMenu();
    }

    function onMenu() as Boolean {
        if (_index >= 0) {
            WatchUi.pushView(new WatchUi.Confirmation("Delete session?"), new DeleteDelegate(_v, _index), WatchUi.SLIDE_IMMEDIATE);
        }
        return true;
    }
}

class DeleteDelegate extends WatchUi.ConfirmationDelegate {
    private var _v as SummaryView;
    private var _index as Number;

    function initialize(v as SummaryView, index as Number) {
        ConfirmationDelegate.initialize();
        _v = v;
        _index = index;
    }

    // Removes the session; the summary closes itself in onShow and the history menu rebuilds.
    function onResponse(r as WatchUi.Confirm) as Boolean {
        if (r == WatchUi.CONFIRM_YES) {
            History.removeAt(_index);
            _v.deleted = true;
        }
        return true;
    }
}
