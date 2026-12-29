import Toybox.Lang;
import Toybox.Test;

// Builds small Ogg pages: one packet of `size` bytes each, with a correct checksum.
module OggPages {
    function page(flags as Number, time as Number, serial as Number, seq as Number, size as Number) as ByteArray {
        var b = [0x4F, 0x67, 0x67, 0x53, 0, flags]b;
        b.addAll(new [21]b);
        put(b, 6, time);
        put(b, 10, time < 0 ? -1 : 0);
        put(b, 14, serial);
        put(b, 18, seq);
        b[26] = 1;
        b.add(size);
        for (var i = 0; i < size; i++) { b.add((i * 7 + seq) & 0xFF); }
        put(b, 22, crc(b));
        return b;
    }

    // One capture as the watch delivers it: two header pages, then `n` pages of 1000 samples.
    function piece(serial as Number, n as Number) as ByteArray {
        var b = page(2, 0, serial, 0, 19);
        b.addAll(page(0, 0, serial, 1, 40));
        for (var i = 1; i <= n; i++) { b.addAll(page(i == n ? 4 : 0, i * 1000, serial, i + 1, 60)); }
        return b;
    }

    function put(b as ByteArray, at as Number, v as Number) as Void {
        b.encodeNumber(v, Lang.NUMBER_FORMAT_SINT32, {:offset => at, :endianness => Lang.ENDIAN_LITTLE});
    }

    function get(b as ByteArray, at as Number) as Number {
        return b.decodeNumber(Lang.NUMBER_FORMAT_SINT32, {:offset => at, :endianness => Lang.ENDIAN_LITTLE}) as Number;
    }

    // The checksum the slow way, over every byte with the checksum field as zero.
    function crc(b as ByteArray) as Number {
        var c = 0;
        for (var i = 0; i < b.size(); i++) { c = OggCrc.add(c, i >= 22 && i < 26 ? 0 : b[i]); }
        return c;
    }

    // "flags/time/serial/number" per page, "bad" where the checksum is wrong.
    function list(b as ByteArray) as String {
        var out = "";
        while (b.size() > 0) {
            var len = 28 + b[27];
            var p = b.slice(0, len);
            out += p[5] + "/" + get(p, 6) + "/" + get(p, 14) + "/" + get(p, 18) + (crc(p) == get(p, 22) ? " " : "bad ");
            b = b.slice(len, null);
        }
        return out;
    }

    function feed(j as OggJoiner, out as ByteArray, data as ByteArray, step as Number) as Void {
        for (var i = 0; i < data.size(); i += step) {
            out.addAll(j.feed(data.slice(i, i + step < data.size() ? i + step : data.size())));
        }
    }
}

(:test)
function ogg_onePieceIsUnchanged(logger as Test.Logger) as Boolean {
    var j = new OggJoiner();
    var in = OggPages.piece(77, 3);
    var out = []b;
    OggPages.feed(j, out, in, 50);
    out.addAll(j.end());
    return out.equals(in);
}

(:test)
function ogg_twoPiecesBecomeOneStream(logger as Test.Logger) as Boolean {
    var j = new OggJoiner();
    var out = []b;
    OggPages.feed(j, out, OggPages.piece(77, 2), 33);
    j.nextPiece();
    OggPages.feed(j, out, OggPages.piece(-5, 2), 200);
    j.nextPiece();
    OggPages.feed(j, out, OggPages.piece(9, 1), 7);
    out.addAll(j.end());
    var got = OggPages.list(out);
    logger.debug(got);
    // Only the first piece keeps its headers, and only the last page carries the end flag.
    return got.equals("2/0/77/0 0/0/77/1 0/1000/77/2 0/2000/77/3 0/3000/77/4 0/4000/77/5 4/5000/77/6 ");
}

(:test)
function ogg_pauseBeforeAnySoundArrived(logger as Test.Logger) as Boolean {
    var j = new OggJoiner();
    var out = []b;
    j.nextPiece();
    var in = OggPages.piece(8, 1);
    OggPages.feed(j, out, in, 64);
    out.addAll(j.end());
    return out.equals(in);
}

(:test)
function ogg_headersOnlyBeforeThePause(logger as Test.Logger) as Boolean {
    var j = new OggJoiner();
    var out = []b;
    OggPages.feed(j, out, OggPages.page(2, 0, 77, 0, 19), 64);
    j.nextPiece();
    OggPages.feed(j, out, OggPages.piece(8, 1), 64);
    out.addAll(j.end());
    var got = OggPages.list(out);
    logger.debug(got);
    return got.equals("2/0/77/0 0/0/77/1 4/1000/77/2 ");
}

(:test)
function ogg_pageWithoutAPacketEndKeepsItsMark(logger as Test.Logger) as Boolean {
    var j = new OggJoiner();
    var out = []b;
    OggPages.feed(j, out, OggPages.piece(77, 1), 64);
    j.nextPiece();
    var in = OggPages.page(2, 0, 8, 0, 19);
    in.addAll(OggPages.page(0, 0, 8, 1, 40));
    in.addAll(OggPages.page(0, -1, 8, 2, 60));
    in.addAll(OggPages.page(4, 500, 8, 3, 60));
    OggPages.feed(j, out, in, 64);
    out.addAll(j.end());
    var got = OggPages.list(out);
    logger.debug(got);
    return got.equals("2/0/77/0 0/0/77/1 0/1000/77/2 0/-1/77/3 4/1500/77/4 ");
}

(:test)
function ogg_otherDataPassesThrough(logger as Test.Logger) as Boolean {
    var j = new OggJoiner();
    var out = []b;
    var in = new [100]b;
    OggPages.feed(j, out, in, 30);
    j.nextPiece();
    OggPages.feed(j, out, in, 30);
    out.addAll(j.end());
    return out.size() == 200;
}

(:test)
function ogg_zerosMatchTheSlowWay(logger as Test.Logger) as Boolean {
    var slow = 0x12345678;
    for (var i = 0; i < 300; i++) { slow = OggCrc.add(slow, 0); }
    return OggCrc.addZeros(0x12345678, 300) == slow;
}

(:test)
function markers_pauseSitsLeftAndIsHit(logger as Test.Logger) as Boolean {
    var round = Markers.center(466, 466, Markers.PAUSE_DEG);
    var square = Markers.center(448, 486, Markers.PAUSE_DEG);
    logger.debug("round " + round + " square " + square);
    return round[0] < 60 && round[1] == 233 && Markers.hit(round[0], round[1], 466, 466, false) == Markers.PAUSE
        && square[0] < 60 && square[0] > Markers.radius(448, 486) && square[1] == 243
        && Markers.hit(square[0], square[1], 448, 486, false) == Markers.PAUSE;
}

// Many pages in one call, as after a stall. The watchdog that ends the app does not run in unit
// tests, so this checks the result only; the budget was measured in the running app.
(:test)
function ogg_manyPagesAtOnceAfterAPause(logger as Test.Logger) as Boolean {
    var j = new OggJoiner();
    var out = j.feed(OggPages.piece(77, 2));
    j.nextPiece();
    out.addAll(j.feed(OggPages.piece(88, 30)));
    out.addAll(j.end());
    var pages = OggPages.list(out);
    logger.debug(pages);
    return pages.find("bad") == null && pages.find("/88/") == null && pages.find("4/32000/77/") != null;
}

(:test)
function ogg_zerosMatchForALongPage(logger as Test.Logger) as Boolean {
    // Reference value from a separate CRC implementation.
    return OggCrc.addZeros(0x12345678, 65285) == 1616649992;
}

(:test)
function ogg_checksumMatchesTheStandard(logger as Test.Logger) as Boolean {
    var c = 0;
    for (var i = 1; i <= 9; i++) { c = OggCrc.add(c, 0x30 + i); }
    return c == 0x89A1897F;  // published check value of this CRC (CRC-32/POSIX without the final inversion)
}
