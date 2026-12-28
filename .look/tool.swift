import AppKit
let a = CommandLine.arguments
func windows() -> [[String: Any]] { (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? [] }
let src = CGEventSource(stateID: .hidSystemState)
func post(_ e: CGEvent?) { e?.post(tap: .cghidEventTap); usleep(60000) }
switch a[1] {
case "front": print(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "none")
case "trusted": print(AXIsProcessTrusted())
case "panel": // the helper is osascript
  for w in windows() where (w[kCGWindowOwnerName as String] as? String) == "osascript" {
    let b = w[kCGWindowBounds as String] as! [String: Double]
    if b["Width"]! > 200 { print(Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!)); break }
  }
case "list": for w in windows() where (w[kCGWindowLayer as String] as? Int ?? 99) < 25 { print(w[kCGWindowOwnerName as String] ?? "?", w[kCGWindowLayer as String] ?? "?", w[kCGWindowBounds as String] ?? "?") }
case "click":
  let p = CGPoint(x: Double(a[2])!, y: Double(a[3])!)
  post(CGEvent(mouseEventSource: src, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left)); usleep(200000)
  post(CGEvent(mouseEventSource: src, mouseType: .leftMouseDown, mouseCursorPosition: p, mouseButton: .left))
  post(CGEvent(mouseEventSource: src, mouseType: .leftMouseUp, mouseCursorPosition: p, mouseButton: .left))
case "key": let k = CGKeyCode(a[2])!; for d in [true, false] { let e = CGEvent(keyboardEventSource: src, virtualKey: k, keyDown: d); e?.flags = []; post(e) }
default: break
}
