import Toybox.Lang;

// Audio.Capture has no pause: stopping and starting again gives a second, separate Ogg stream. This
// joins the pieces into one stream while they arrive, so players, the watch's own included, and
// servers see an ordinary recording. From the second piece on it drops the two header packets
// (OpusHead, OpusTags) and rewrites each page's stream serial, page number and time (granule
// position). Everything that is not Ogg passes through unchanged.
//
// A page is only passed on when the next one arrives, because pausing has to clear the
// "last page" flag of the page before it.
class OggJoiner {
    private const HEADER = 27;       // bytes before the segment table
    private const HEADER_PACKETS = 2;
    private const FLAG_FIRST = 2;
    private const FLAG_LAST = 4;

    private var _in as ByteArray = []b;       // an incomplete page
    private var _held as ByteArray = []b;     // the newest complete page
    private var _raw as Boolean = false;
    private var _joining as Boolean = false;  // true from the second piece on
    private var _packets as Number = 0;       // header packets passed on so far, at most two
    private var _skip as Number = 0;          // header packets still to drop in this piece
    private var _serial as Number = 0;
    private var _seq as Number = 0;           // number of the next page
    private var _base as Long = 0l;           // granule position where this piece starts
    private var _last as Long = 0l;           // granule position reached

    // Takes captured bytes and returns those that are ready to store.
    function feed(data as ByteArray) as ByteArray {
        if (_raw) { return data; }
        _in.addAll(data);
        var out = []b;
        while (true) {
            var len = pageLength(_in);
            if (len == 0) { return out; }
            if (len < 0) {
                _raw = true;
                out.addAll(end());
                return out;
            }
            var page = _in.slice(0, len);
            _in = _in.slice(len, null);
            if (take(page)) {
                out.addAll(_held);
                _held = page;
            }
        }
        return out;
    }

    // Another capture starts: what follows continues the same stream.
    function nextPiece() as Void {
        if (_raw) { return; }
        _in = []b;
        if (_packets == 0) { return; }  // nothing came so far: the next piece is the first
        _joining = true;
        _skip = _packets;
        _base = _last;
        if (_held.size() > 0 && (_held[5] & FLAG_LAST) != 0) {
            rewrite(_held, _held[5] & ~FLAG_LAST, granule(_held), number(_held, 14), number(_held, 18));
        }
    }

    // The bytes still held back; the recording is over.
    function end() as ByteArray {
        var out = []b;
        out.addAll(_held);
        out.addAll(_in);
        _held = []b;
        _in = []b;
        return out;
    }

    // For a paused note that outlives the app: everything but the held page, small enough to sit in
    // one Storage value. An incomplete page is left out; the next piece would drop it anyway.
    function state() as Dictionary {
        return {"raw" => _raw, "join" => _joining, "pkt" => _packets, "skip" => _skip, "ser" => _serial,
            "seq" => _seq, "base" => _base, "last" => _last};
    }

    // The newest page, not passed on yet: nextPiece() may still have to clear its "last page" flag.
    function held() as ByteArray {
        return _held;
    }

    function restore(state as Dictionary, held as ByteArray) as Void {
        _in = []b;
        _held = held;
        _raw = state["raw"] as Boolean;
        _joining = state["join"] as Boolean;
        _packets = state["pkt"] as Number;
        _skip = state["skip"] as Number;
        _serial = state["ser"] as Number;
        _seq = state["seq"] as Number;
        _base = (state["base"] as Long).toLong();
        _last = (state["last"] as Long).toLong();
    }

    // The length of the page `b` starts with, 0 while it is incomplete, -1 when it is no Ogg page.
    private function pageLength(b as ByteArray) as Number {
        if (b.size() < HEADER) { return 0; }
        if (b[0] != 0x4F || b[1] != 0x67 || b[2] != 0x67 || b[3] != 0x53) { return -1; }
        var table = b[26];
        if (b.size() < HEADER + table) { return 0; }
        var len = HEADER + table;
        for (var i = 0; i < table; i++) { len += b[HEADER + i]; }
        return b.size() < len ? 0 : len;
    }

    // Fits a page into the stream; false when it is a repeated header to leave out.
    private function take(page as ByteArray) as Boolean {
        if (_skip > 0) {
            _skip -= packetEnds(page);
            return false;
        }
        if (_packets < HEADER_PACKETS) {
            var ended = _packets + packetEnds(page);
            _packets = ended > HEADER_PACKETS ? HEADER_PACKETS : ended;
        }
        var time = granule(page);
        if (_joining) {
            if (time >= 0) { time += _base; }  // -1: no packet ends on this page
            rewrite(page, page[5] & ~FLAG_FIRST, time, _serial, _seq);
        } else {
            _serial = number(page, 14);
            _seq = number(page, 18);
        }
        _seq++;
        if (time >= 0) { _last = time; }
        return true;
    }

    private function packetEnds(page as ByteArray) as Number {
        var ended = 0;
        for (var i = 0; i < page[26]; i++) {
            if (page[HEADER + i] < 255) { ended++; }
        }
        return ended;
    }

    private function number(b as ByteArray, at as Number) as Number {
        return b.decodeNumber(Lang.NUMBER_FORMAT_SINT32, {:offset => at, :endianness => Lang.ENDIAN_LITTLE}) as Number;
    }

    private function put(b as ByteArray, at as Number, v as Number) as Void {
        b.encodeNumber(v, Lang.NUMBER_FORMAT_SINT32, {:offset => at, :endianness => Lang.ENDIAN_LITTLE});
    }

    private function granule(b as ByteArray) as Long {
        return (number(b, 10).toLong() << 32) | (number(b, 6).toLong() & 0xFFFFFFFFl);
    }

    // Changes header fields and the checksum. The checksum is linear, so it is enough to add that
    // of the difference, which is zero after byte 21: summing the whole page byte by byte would be
    // slow enough here to trip the watchdog.
    private function rewrite(page as ByteArray, flags as Number, time as Long, serial as Number, seq as Number) as Void {
        var before = page.slice(5, 22);
        page[5] = flags;
        put(page, 6, (time & 0xFFFFFFFFl).toNumber());
        put(page, 10, (time >> 32).toNumber());
        put(page, 14, serial);
        put(page, 18, seq);
        var crc = 0;
        for (var i = 0; i < before.size(); i++) {
            crc = OggCrc.add(crc, before[i] ^ page[5 + i]);
        }
        put(page, 22, number(page, 22) ^ OggCrc.addZeros(crc, page.size() - 22));
    }
}

// Ogg's checksum: CRC-32 with polynomial 0x04C11DB7, highest bit first, starting at 0. Works on four
// bits at a time from small tables: after a stall the watch hands over many pages at once, and the
// watchdog ends the app when one call takes too long. Bit by bit, 10 pages were enough (simulator,
// 2026-12-29).
module OggCrc {
    const POLY = 0x04C11DB7;
    // What the four bits shifted out at the top add back.
    const CARRY = [0, 79764919, 159529838, 222504665, 319059676, 398814059, 445009330, 507990021,
        638119352, 583659535, 797628118, 726387553, 890018660, 835552979, 1015980042, 944750013] as Array<Number>;
    // x^(8 * 2^k) for k = 0..15, enough for the longest Ogg page (65307 bytes).
    const POWERS = [256, 65536, 79764919, 1225615245, -391883259, 1975404215, -433943791, 1451220459,
        -1996611017, 243629681, 1879172134, 123593394, -248873072, -256597567, 1492413452, -1019651362] as Array<Number>;
    // The 16 small multiples of each power, made at first use.
    var _multiples as Array<Array<Number>?> = new [16] as Array<Array<Number>?>;

    function add(crc as Number, byte as Number) as Number {
        crc ^= byte << 24;
        crc = (crc << 4) ^ CARRY[(crc >> 28) & 15];
        return (crc << 4) ^ CARRY[(crc >> 28) & 15];
    }

    // The checksum after n more zero bytes (n < 65536): multiplies by x^(8n), one step per set bit of n.
    function addZeros(crc as Number, n as Number) as Number {
        for (var k = 0; n > 0; k++) {
            if ((n & 1) != 0) {
                var m = multiples(k);
                var r = 0;
                for (var i = 28; i >= 0; i -= 4) {
                    r = (r << 4) ^ CARRY[(r >> 28) & 15] ^ m[(crc >> i) & 15];
                }
                crc = r;
            }
            n = n >> 1;
        }
        return crc;
    }

    function multiples(k as Number) as Array<Number> {
        if (_multiples[k] == null) {
            var m = new [16] as Array<Number>;
            m[0] = 0;
            m[1] = POWERS[k];
            for (var i = 2; i < 16; i++) {
                var h = m[i / 2];
                m[i] = (h < 0 ? (h << 1) ^ POLY : h << 1) ^ ((i & 1) != 0 ? m[1] : 0);
            }
            _multiples[k] = m;
        }
        return _multiples[k] as Array<Number>;
    }
}
