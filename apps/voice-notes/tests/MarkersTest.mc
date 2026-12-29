import Toybox.Lang;
import Toybox.Math;
import Toybox.Test;

(:test)
function markers_saveSitsUpperRightDiscardLowerRight(logger as Test.Logger) as Boolean {
    var s = Markers.center(466, 466, Markers.SAVE_DEG);
    var d = Markers.center(466, 466, Markers.DISCARD_DEG);
    logger.debug("save " + s + " discard " + d);
    return s[0] > 350 && s[1] < 233 && d[0] > 350 && d[1] > 233 && s[0] == d[0];
}

(:test)
function markers_hitOnEachMarkerAndNowhereElse(logger as Test.Logger) as Boolean {
    var s = Markers.center(466, 466, Markers.SAVE_DEG);
    var d = Markers.center(466, 466, Markers.DISCARD_DEG);
    return Markers.hit(s[0], s[1], 466, 466, false) == Markers.SAVE
        && Markers.hit(d[0] + 20, d[1] - 20, 466, 466, false) == Markers.DISCARD
        && Markers.hit(233, 233, 466, 466, false) == 0
        && Markers.hit(233, 40, 466, 466, false) == 0;
}

(:test)
function markers_rectangleHugsTheRightEdge(logger as Test.Logger) as Boolean {
    // Venu X1: 448 x 486, START and BACK on the right edge above and below the middle.
    var s = Markers.center(448, 486, Markers.SAVE_DEG);
    var d = Markers.center(448, 486, Markers.DISCARD_DEG);
    logger.debug("save " + s + " discard " + d);
    return s[0] == d[0] && s[0] > 400 && s[0] + Markers.radius(448, 486) < 448
        && s[1] < 243 && d[1] > 243 && Markers.hit(s[0], s[1], 448, 486, false) == Markers.SAVE;
}

(:test)
function markers_smallRoundStaysOnScreen(logger as Test.Logger) as Boolean {
    // fenix 8 Solar 47 mm: 260 x 260 MIP, the smallest supported screen.
    var s = Markers.center(260, 260, Markers.SAVE_DEG);
    var r = Markers.radius(260, 260);
    var dx = s[0] - 130;
    var dy = s[1] - 130;
    var reach = Math.sqrt(dx * dx + dy * dy) + r;
    logger.debug("save " + s + " reach " + reach);
    return reach < 130 && r >= 16;
}

(:test)
function markers_pausedBackLeavesAndDiscardMovesToDown(logger as Test.Logger) as Boolean {
    var sizes = [[466, 466], [390, 390], [260, 260], [448, 486]];
    for (var i = 0; i < sizes.size(); i++) {
        var w = sizes[i][0];
        var h = sizes[i][1];
        var b = Markers.center(w, h, Markers.DISCARD_DEG);
        var x = Markers.center(w, h, Markers.DISCARD_PAUSED_DEG);
        var p = Markers.center(w, h, Markers.PAUSE_DEG);
        logger.debug(w + "x" + h + " leave " + b + " discard " + x);
        if (Markers.hit(b[0], b[1], w, h, true) != Markers.LEAVE
            || Markers.hit(x[0], x[1], w, h, true) != Markers.DISCARD
            || Markers.hit(p[0], p[1], w, h, true) != Markers.PAUSE
            || Markers.hit(x[0], x[1], w, h, false) == Markers.DISCARD
            || x[0] >= w / 2 || x[1] <= h / 2) { return false; }
    }
    return true;
}
