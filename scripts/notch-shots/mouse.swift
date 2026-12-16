// Small mouse helper for notch-shots.sh.
//   mouse geometry          -> "<width> <height> <scale>" of the main display, in points
//   mouse click <x> <y>     -> move to the point (top-left origin of the main display) and click
//   mouse hover <x> <y>     -> move only
//   mouse where             -> current pointer position, top-left origin
import AppKit
import CoreGraphics

let args = CommandLine.arguments
guard args.count >= 2 else { print("usage: mouse geometry | click x y | hover x y | where"); exit(2) }

switch args[1] {
case "geometry":
    let screen = NSScreen.screens[0]
    print(Int(screen.frame.width), Int(screen.frame.height), Int(screen.backingScaleFactor))
case "where":
    let p = CGEvent(source: nil)?.location ?? .zero
    print(Int(p.x), Int(p.y))
case "click", "hover":
    guard args.count >= 4, let x = Double(args[2]), let y = Double(args[3]) else { exit(2) }
    let p = CGPoint(x: x, y: y)
    CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap)
    usleep(300_000)
    if args[1] == "click" {
        CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap)
        usleep(60_000)
        CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap)
    }
default:
    exit(2)
}
