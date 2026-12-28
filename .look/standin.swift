import AppKit
let app = NSApplication.shared; app.setActivationPolicy(.regular)
let w = NSWindow(contentRect: NSRect(x: 60, y: 90, width: 900, height: 560), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
w.title = "Stand-in for the Claude app"
let v = w.contentView!; v.wantsLayer = true; v.layer?.backgroundColor = NSColor(white: 0.97, alpha: 1).cgColor
let t = NSTextView(frame: NSRect(x: 80, y: 30, width: 740, height: 60)); t.string = "The message box"; t.font = .systemFont(ofSize: 15); t.backgroundColor = .white
v.addSubview(t); w.makeKeyAndOrderFront(nil); w.makeFirstResponder(t); app.activate(ignoringOtherApps: true)
app.run()
