import AppKit
let p = Int(CommandLine.arguments[1])!
for w in CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]] where w[kCGWindowOwnerPID as String] as? Int == p && w[kCGWindowLayer as String] as? Int == 0 { let b = w[kCGWindowBounds as String] as! [String: Any]; if b["Height"] as! Double > 200 { print(w[kCGWindowNumber as String]!) } }
