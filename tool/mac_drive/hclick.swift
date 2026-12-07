import CoreGraphics
import Foundation
// usage: hclick <pid> <windowId> x y [holdMs|r]   (window points; r = right-click; refuses unless that window is frontmost-on-screen at the point; holdMs = long-press)
let a = CommandLine.arguments
let pid = Int(a[1])!, wid = Int(a[2])!, x = Double(a[3])!, y = Double(a[4])!
let right = a.count > 5 && a[5] == "r"
let hold = a.count > 5 && !right ? UInt32(a[5])! * 1000 : 80_000
let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
guard let w = l.first(where: { ($0["kCGWindowNumber"] as? Int) == wid }) else { print("REFUSED: window not on screen"); exit(2) }
let b = w["kCGWindowBounds"] as! [String: Double]
let p = CGPoint(x: b["X"]! + x, y: b["Y"]! + y)
// topmost normal-layer window under the point must be ours
if let top = l.first(where: { ($0["kCGWindowLayer"] as? Int) == 0 && {
  let r = $0["kCGWindowBounds"] as! [String: Double]
  return CGRect(x: r["X"]!, y: r["Y"]!, width: r["Width"]!, height: r["Height"]!).contains(p) }($0) }),
  (top["kCGWindowOwnerPID"] as? Int) != pid { print("REFUSED: covered by \(top["kCGWindowOwnerName"] ?? "?")"); exit(3) }
for t in right ? [CGEventType.mouseMoved, .rightMouseDown, .rightMouseUp] : [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] {
  let e = CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: right ? .right : .left)!
  e.post(tap: .cghidEventTap); usleep(t == .leftMouseDown ? hold : 80_000)
}
print("clicked", p)
