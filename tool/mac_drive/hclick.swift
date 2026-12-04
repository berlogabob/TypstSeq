import CoreGraphics
import Foundation
// usage: hclick <pid> <windowId> x y   (window points; refuses unless that window is frontmost-on-screen at the point)
let a = CommandLine.arguments
let pid = Int(a[1])!, wid = Int(a[2])!, x = Double(a[3])!, y = Double(a[4])!
let l = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
guard let w = l.first(where: { ($0["kCGWindowNumber"] as? Int) == wid }) else { print("REFUSED: window not on screen"); exit(2) }
let b = w["kCGWindowBounds"] as! [String: Double]
let p = CGPoint(x: b["X"]! + x, y: b["Y"]! + y)
// topmost normal-layer window under the point must be ours
if let top = l.first(where: { ($0["kCGWindowLayer"] as? Int) == 0 && {
  let r = $0["kCGWindowBounds"] as! [String: Double]
  return CGRect(x: r["X"]!, y: r["Y"]!, width: r["Width"]!, height: r["Height"]!).contains(p) }($0) }),
  (top["kCGWindowOwnerPID"] as? Int) != pid { print("REFUSED: covered by \(top["kCGWindowOwnerName"] ?? "?")"); exit(3) }
for t in [CGEventType.mouseMoved, .leftMouseDown, .leftMouseUp] {
  let e = CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)!
  e.post(tap: .cghidEventTap); usleep(80_000)
}
print("clicked", p)
