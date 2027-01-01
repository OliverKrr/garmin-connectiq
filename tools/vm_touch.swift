// Taps and swipes on the Connect IQ simulator's watch screen, run inside the VM by
// `tools/ciq-vm.sh touch` (`just vm touch`). Coordinates are watch-screen pixels.
//
//   vm_touch tap X Y
//   vm_touch hold X Y          (1.5 s; on the UP button it opens MENU)
//   vm_touch swipe X1 Y1 X2 Y2
//
// The mapping to screen points is calibrated for the default device (fenix9pro51mm, 466 px) in
// the simulator window where `just dev` opens it: watch (x, y) -> point (286.5 + 0.98x, 253 + 0.99y).
// For another device, take `just vm peek`, find two known screen features and fit the line again
// (bin/vm/screen.png is in pixels, twice the points). A click on the device image outside the
// screen presses its button: on fenix9pro51mm START is at (523, 73), BACK at (523, 395),
// UP at (-91, 250), DOWN at (-52, 421).
import CoreGraphics
import Foundation

func point(_ x: Double, _ y: Double) -> CGPoint {
    CGPoint(x: 286.5 + 0.98 * x, y: 253 + 0.99 * y)
}

func post(_ type: CGEventType, _ p: CGPoint) {
    CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: p, mouseButton: .left)!
        .post(tap: .cghidEventTap)
}

let args = Array(CommandLine.arguments.dropFirst())
let n = args.dropFirst().compactMap { Double($0) }
if (args.first == "tap" || args.first == "hold") && n.count == 2 {
    let p = point(n[0], n[1])
    post(.mouseMoved, p); usleep(100_000)
    post(.leftMouseDown, p); usleep(args.first == "hold" ? 1_500_000 : 80_000)
    post(.leftMouseUp, p)
} else if args.first == "swipe" && n.count == 4 {
    let a = point(n[0], n[1]), b = point(n[2], n[3])
    post(.mouseMoved, a); usleep(100_000)
    post(.leftMouseDown, a)
    for i in 1...10 {
        let f = Double(i) / 10
        post(.leftMouseDragged, CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f))
        usleep(15_000)
    }
    post(.leftMouseUp, b)
} else {
    FileHandle.standardError.write("usage: vm_touch tap|hold X Y | swipe X1 Y1 X2 Y2\n".data(using: .utf8)!)
    exit(2)
}
