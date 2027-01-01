// Real mouse and keyboard input. input move X Y | click X Y [MS] | key CODE [MS] | pan DY | size
import ApplicationServices
import Foundation
let a = CommandLine.arguments
func n(_ i: Int, _ d: Double = 0) -> Double { a.count > i ? Double(a[i]) ?? d : d }
func mouse(_ t: CGEventType, _ p: CGPoint) {
    CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)?.post(tap: .cghidEventTap)
}
func wait(_ ms: Double) { usleep(UInt32(ms * 1000)) }
switch a[1] {
case "size":
    let b = CGDisplayBounds(CGMainDisplayID())
    print(Int(b.width), Int(b.height))
    print("may post events", CGPreflightPostEventAccess(), "trusted", AXIsProcessTrusted(), "pointer", CGEvent(source: nil)?.location ?? .zero)
case "move":
    mouse(.mouseMoved, CGPoint(x: n(2), y: n(3)))
case "click":
    let p = CGPoint(x: n(2), y: n(3))
    mouse(.mouseMoved, p); wait(150)
    mouse(.leftMouseDown, p); wait(n(4, 120))
    mouse(.leftMouseUp, p)
case "key":
    CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(n(2)), keyDown: true)?.post(tap: .cghidEventTap)
    wait(n(3, 120))
    CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(n(2)), keyDown: false)?.post(tap: .cghidEventTap)
case "pan":   // Two fingers on a trackpad.
    for i in 0..<12 {
        let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: Int32(n(2)), wheel2: 0, wheel3: 0)
        e?.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        e?.setIntegerValueField(.scrollWheelEventScrollPhase, value: i == 0 ? 1 : i == 11 ? 4 : 2)
        e?.post(tap: .cghidEventTap); wait(30)
    }
case "modes":
    let o = [kCGDisplayShowDuplicateLowResolutionModes: true] as CFDictionary
    for m in (CGDisplayCopyAllDisplayModes(CGMainDisplayID(), o) as? [CGDisplayMode]) ?? [] { print(m.width, m.height, m.pixelWidth, m.pixelHeight, terminator: " | ") }
    print()
default: exit(2)
}
