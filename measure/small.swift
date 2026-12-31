// What a window needs at least: the picture goes from the shared memory into one of two surfaces, and the window server scales it.
import AppKit
import IOSurface
let W = Int(CommandLine.arguments[2])!, H = Int(CommandLine.arguments[3])!
let fd = open(CommandLine.arguments[1], O_RDONLY)
let from = mmap(nil, 16 << 20, PROT_READ, MAP_SHARED, fd, 0)!
let s = (0..<2).map { _ in IOSurface(properties: [.width: W, .height: H, .bytesPerElement: 4, .pixelFormat: 0x42475241])! }
let app = NSApplication.shared
app.setActivationPolicy(.regular)
let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 405, height: 720), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
let v = NSView(); let l = CALayer(); v.layer = l; v.wantsLayer = true; l.isOpaque = true; w.contentView = v
w.center(); w.makeKeyAndOrderFront(nil)
var n = 0
Timer.scheduledTimer(withTimeInterval: 1.0 / 60, repeats: true) { _ in
    let t = s[n & 1]; n += 1
    t.lock(options: [], seed: nil)
    for y in 0..<H { memcpy(t.baseAddress + y * t.bytesPerRow, from + ((y + n * 4) % H) * W * 4, W * 4) }
    t.unlock(options: [], seed: nil)
    CATransaction.begin(); CATransaction.setDisableActions(true); l.contents = t; CATransaction.commit()
}
app.activate(ignoringOtherApps: true)
app.run()
