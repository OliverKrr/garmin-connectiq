import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

// The save and discard cues shown while recording, at the edge next to the button that does it,
// as Garmin's own activity screens do: a green check by START (upper right) and a red X by BACK
// (lower right); and pause or resume by UP, at the left edge. While paused BACK leaves the app and
// keeps the note, so a grey arrow takes that place and the red X moves to DOWN (lower left).
// Pure geometry, so the hit test is unit-tested.
// Also the button hints: watches with only START and BACK (Venu 4, Venu X1, Approach S72) have no
// DOWN or MENU key, so the hints name the swipe and the long press instead.
module Markers {
    const SAVE = 1;
    const DISCARD = 2;
    const PAUSE = 3;
    const LEAVE = 4;
    // Degrees above (+) or below (-) the 3 o'clock line: START and BACK on the fenix 9 Pro.
    const SAVE_DEG = 30;
    const DISCARD_DEG = -30;
    const PAUSE_DEG = 180;
    // DOWN is at -150; 5 degrees lower keeps the X's tap area clear of the pause cue's.
    const DISCARD_PAUSED_DEG = -145;

    // The marker's centre on a screen of width w and height h. Every supported watch has START at
    // about 2 o'clock and BACK at about 4 o'clock (simulator.json key positions, 21-31 degrees off
    // the 3 o'clock line). On a round screen the cue sits on that ray just inside the edge; on the
    // rectangular Venu X1 (w != h) it hugs the right edge at the same height.
    function center(w as Number, h as Number, deg as Number) as Array<Number> {
        var m = (w < h ? w : h) / 40;
        var a = Math.toRadians(deg);
        if (w != h) {
            var c = Math.cos(a);
            var dy = (w / 2 * Math.sin(a) / (c < 0 ? -c : c)).toNumber();
            return [c < 0 ? radius(w, h) + m : w - radius(w, h) - m, h / 2 - dy];
        }
        var r = w / 2 - radius(w, h) - m;
        return [w / 2 + (r * Math.cos(a)).toNumber(), h / 2 - (r * Math.sin(a)).toNumber()];
    }

    function radius(w as Number, h as Number) as Number {
        return (w < h ? w : h) / 16;
    }

    // SAVE, DISCARD, PAUSE, LEAVE or 0 for a tap at (x, y); the hit area is twice the drawn radius.
    function hit(x as Number, y as Number, w as Number, h as Number, paused as Boolean) as Number {
        var reach = radius(w, h) * 2;
        if (near(x, y, center(w, h, SAVE_DEG), reach)) { return SAVE; }
        if (near(x, y, center(w, h, DISCARD_DEG), reach)) { return paused ? LEAVE : DISCARD; }
        if (near(x, y, center(w, h, PAUSE_DEG), reach)) { return PAUSE; }
        if (paused && near(x, y, center(w, h, DISCARD_PAUSED_DEG), reach)) { return DISCARD; }
        return 0;
    }

    function near(x as Number, y as Number, c as Array<Number>, reach as Number) as Boolean {
        var dx = x - c[0];
        var dy = y - c[1];
        return dx * dx + dy * dy <= reach * reach;
    }

    // True when the watch has a DOWN key (and with it UP and MENU); false on two-button watches.
    function hasDown() as Boolean {
        return (System.getDeviceSettings().inputButtons & System.BUTTON_INPUT_DOWN) != 0;
    }

    // `paused` turns the pause cue into one for resuming, and adds the one for leaving.
    function draw(dc as Graphics.Dc, paused as Boolean) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var r = radius(w, h);
        var pen = r / 4 < 2 ? 2 : r / 4;
        dc.setPenWidth(pen);
        var s = center(w, h, SAVE_DEG);
        dc.setColor(Graphics.COLOR_GREEN, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(s[0], s[1], r);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(s[0] - r / 2, s[1], s[0] - r / 8, s[1] + r * 2 / 5);
        dc.drawLine(s[0] - r / 8, s[1] + r * 2 / 5, s[0] + r / 2, s[1] - r * 2 / 5);
        var d = center(w, h, paused ? DISCARD_PAUSED_DEG : DISCARD_DEG);
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(d[0], d[1], r);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var k = r * 2 / 5;
        dc.drawLine(d[0] - k, d[1] - k, d[0] + k, d[1] + k);
        dc.drawLine(d[0] - k, d[1] + k, d[0] + k, d[1] - k);
        if (paused) {
            var l = center(w, h, DISCARD_DEG);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(l[0], l[1], r);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.drawLine(l[0] + k / 2, l[1] - k, l[0] - k / 2, l[1]);
            dc.drawLine(l[0] - k / 2, l[1], l[0] + k / 2, l[1] + k);
        }
        dc.setPenWidth(1);
        var p = center(w, h, PAUSE_DEG);
        dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(p[0], p[1], r);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (paused) {
            dc.fillPolygon([[p[0] - k * 3 / 4, p[1] - k], [p[0] - k * 3 / 4, p[1] + k], [p[0] + k, p[1]]]);
        } else {
            dc.fillRectangle(p[0] - k, p[1] - k, k * 3 / 4, k * 2);
            dc.fillRectangle(p[0] + k / 4, p[1] - k, k * 3 / 4, k * 2);
        }
    }
}
