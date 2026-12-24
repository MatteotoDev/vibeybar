// VibeyBar: the window with the installer and the editor. The Touch Bar itself is drawn by ~/.devbar/devbar-app.
import Cocoa
import WebKit

let home = NSHomeDirectory(), DB = home + "/.devbar"
func sysctl(_ n: String) -> String {
    var size = 0; sysctlbyname(n, nil, &size, nil, 0); guard size > 0 else { return "" }
    var b = [CChar](repeating: 0, count: size); sysctlbyname(n, &b, &size, nil, 0); return String(cString: b)
}
@discardableResult func run(_ path: String, _ args: [String]) -> Int32 {
    let t = Process(); t.executableURL = URL(fileURLWithPath: path); t.arguments = args
    t.standardOutput = FileHandle.nullDevice; t.standardError = FileHandle.nullDevice
    do { try t.run() } catch { return -1 }
    t.waitUntilExit(); return t.terminationStatus
}
func running() -> Bool { run("/usr/bin/pgrep", ["-x", "devbar-app"]) == 0 }
// MacBook Pros that shipped with a Touch Bar.
let touchBarModels: Set<String> = ["MacBookPro13,2", "MacBookPro13,3", "MacBookPro14,2", "MacBookPro14,3", "MacBookPro15,1", "MacBookPro15,2", "MacBookPro15,3", "MacBookPro15,4",
    "MacBookPro16,1", "MacBookPro16,2", "MacBookPro16,3", "MacBookPro16,4", "MacBookPro17,1", "Mac14,7"]

weak var page: WKWebView?
var busy = false
func resources() -> URL { Bundle.main.resourceURL! }
// ---- talking to the page ----
func tell(_ type: String, _ data: [String: Any]) {
    var m = data; m["type"] = type
    guard let d = try? JSONSerialization.data(withJSONObject: m), let s = String(data: d, encoding: .utf8) else { return }
    DispatchQueue.main.async { page?.evaluateJavaScript("window.vibeyNative && window.vibeyNative(\(s))", completionHandler: nil) }
}
func startBar() -> Bool {
    let me = "gui/\(getuid())", a = home + "/Library/LaunchAgents/com.devbar.pro.plist", b = DB + "/com.devbar.pro.plist"
    run("/bin/launchctl", ["bootstrap", me, FileManager.default.fileExists(atPath: a) ? a : b]); Thread.sleep(forTimeInterval: 1); return running()
}
func sendState() {
    let icons = atlas()
    DispatchQueue.global(qos: .userInitiated).async {
        let model = sysctl("hw.model"), v = ProcessInfo.processInfo.operatingSystemVersion
        let free = (try? URL(fileURLWithPath: home).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage ?? 0
        let projects = ((try? String(contentsOfFile: DB + "/projects.txt", encoding: .utf8)) ?? "").split(separator: "\n").map { String($0.split(separator: "|", omittingEmptySubsequences: false).first ?? "") }.filter { !$0.isEmpty }
        let layout = (try? String(contentsOfFile: DB + "/layout.json", encoding: .utf8)) ?? ""
        tell("state", ["setup": UserDefaults.standard.bool(forKey: "setupDone"), "installed": FileManager.default.isExecutableFile(atPath: DB + "/devbar-app"),
            "model": model, "touchbar": touchBarModels.contains(model), "os": "\(v.majorVersion).\(v.minorVersion)", "freeGB": Int(free / 1_000_000_000),
            "mtmr": run("/usr/bin/pgrep", ["-x", "MTMR"]) == 0, "projects": projects, "layout": layout, "icons": icons])
    }
}
// The real icons of the apps on this Mac, drawn into one strip in the order the page expects.
func atlas() -> String {
    let n = 28, s: CGFloat = 96
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n * Int(s), pixelsHigh: Int(s), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return "" }
    NSGraphicsContext.saveGraphicsState(); defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); NSGraphicsContext.current?.imageInterpolation = .high
    func cell(_ i: Int) -> NSRect { NSRect(x: CGFloat(i) * s, y: 0, width: s, height: s) }
    NSImage(contentsOf: resources().appendingPathComponent("web/icons.png"))?.draw(in: NSRect(x: 0, y: 0, width: CGFloat(n) * s, height: s))
    let apps: [Int: String] = [0: "Claude", 1: "ChatGPT", 9: "Terminal", 10: "Siri", 11: "Finder", 12: "Xcode", 13: "Notes", 14: "Mail", 15: "App Store", 16: "Calculator", 17: "Calendar", 23: "Screenshot", 24: "Activity Monitor", 25: "Mission Control", 27: "Safari"]
    let dirs = ["/Applications", "/System/Applications", "/System/Applications/Utilities", "/System/Library/CoreServices", home + "/Applications"]
    for (i, a) in apps {
        guard let p = dirs.map({ "\($0)/\(a).app" }).first(where: { FileManager.default.fileExists(atPath: $0) }) else { continue }
        NSColor.clear.setFill(); cell(i).fill(using: .copy); NSWorkspace.shared.icon(forFile: p).draw(in: cell(i))
    }
    for (i, f) in [18: "", 19: "/Desktop", 20: "/Downloads", 21: "/Documents", 22: "/Pictures"] { NSWorkspace.shared.icon(forFile: home + f).draw(in: cell(i)) }
    guard let d = rep.representation(using: .png, properties: [:]) else { return "" }
    return "data:image/png;base64," + d.base64EncodedString()
}

// ---- install and apply ----
func install(_ on: [String: Bool]) {
    if busy { return }; busy = true
    let t = Process(), out = Pipe(); t.executableURL = URL(fileURLWithPath: "/bin/bash"); t.arguments = [resources().appendingPathComponent("payload/setup.sh").path]
    var env = ProcessInfo.processInfo.environment
    for (k, v) in ["LOGIN": "login", "STATUS": "status", "HOOKS": "hooks"] { env[k] = on[v] == false ? "0" : "1" }
    t.environment = env; t.standardOutput = out; t.standardError = FileHandle.nullDevice
    DispatchQueue.global(qos: .userInitiated).async {
        var err = "", notes: [String] = [], buf = ""
        do { try t.run() } catch { finish(false, "Setup could not start: \(error.localizedDescription)", []); return }
        while true {
            let d = out.fileHandleForReading.availableData; if d.isEmpty { break }
            buf += String(data: d, encoding: .utf8) ?? ""
            while let nl = buf.firstIndex(of: "\n") {
                let l = String(buf[..<nl]); buf = String(buf[buf.index(after: nl)...])
                if l.hasPrefix("@"), let p = Int(l.dropFirst()) { tell("progress", ["pct": p]) }
                else if l.hasPrefix("!") { err = String(l.dropFirst()) } else if l.hasPrefix("?") { notes.append(String(l.dropFirst())) }
            }
        }
        t.waitUntilExit()
        finish(t.terminationStatus == 0 && err.isEmpty, err.isEmpty ? "Setup stopped early." : err, notes)
    }
}
func finish(_ ok: Bool, _ err: String, _ notes: [String]) { DispatchQueue.main.async { busy = false }; tell("installed", ["ok": ok, "error": ok ? "" : err, "notes": notes]) }
func apply(_ json: String) {
    guard FileManager.default.isExecutableFile(atPath: DB + "/devbar-app") else { tell("applied", ["ok": false, "error": "Run the installer first"]); return }
    guard let d = json.data(using: .utf8), let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], j["items"] is [String] else { tell("applied", ["ok": false, "error": "That layout could not be read"]); return }
    do { try d.write(to: URL(fileURLWithPath: DB + "/layout.json"), options: .atomic) } catch { tell("applied", ["ok": false, "error": "Could not save the layout"]); return }
    DispatchQueue.global().async { let ok = running() || startBar(); tell("applied", ["ok": ok, "error": ok ? "" : "Saved, but the bar is not running"]) }
}

// ---- the Accessibility permission: explain it, then let macOS ask ----
func axState() -> String { ((try? String(contentsOfFile: DB + "/ax", encoding: .utf8)) ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }   // written by the bar: 1 allowed, 0 not
func openAccessibility() { if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") { NSWorkspace.shared.open(u) } }
func askAccessibility() {
    try? "1".write(toFile: DB + "/ax.ask", atomically: true, encoding: .utf8)
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { if axState() == "0" { openAccessibility() } }   // the bar looks every 2 seconds
}

final class App: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate {
    var win: NSWindow!, web: WKWebView!
    var asked = false, waiting = false
    func checkAccess() {   // once a second
        let s = axState()
        if waiting, s == "1" {
            waiting = false; NSApp.activate(ignoringOtherApps: true)
            let a = NSAlert(); a.messageText = "All set"; a.informativeText = "Vibey can now see when Claude or ChatGPT is replying."; a.beginSheetModal(for: win)
        }
        guard s == "0", !asked, !busy, win.isVisible, win.attachedSheet == nil else { return }
        asked = true
        DispatchQueue.global().async {
            guard running() else { DispatchQueue.main.async { self.asked = false }; return }
            DispatchQueue.main.async {
                guard self.win.attachedSheet == nil else { self.asked = false; return }
                let a = NSAlert()
                a.messageText = "Vibey needs one permission"
                a.informativeText = "Accessibility lets Vibey see when Claude or ChatGPT is replying, and lets your play and skip buttons work. It only reads button names. It never reads your messages, types for you or approves anything.\n\nPress Allow, then turn on the switch next to Vibey Touch Bar."
                a.addButton(withTitle: "Allow"); a.addButton(withTitle: "Not Now")
                a.beginSheetModal(for: self.win) { if $0 == .alertFirstButtonReturn { self.waiting = true; askAccessibility() } }
            }
        }
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        menu()
        let c = WKWebViewConfiguration(); c.userContentController.add(self, name: "vibey")
        let area = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
        let k = min(1, (area.height - 12) / 800, (area.width - 12) / 1280)
        let size = NSSize(width: (1280 * k).rounded(), height: (800 * k).rounded())
        win = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        win.title = "VibeyBar"; win.titleVisibility = .hidden; win.titlebarAppearsTransparent = true
        win.contentAspectRatio = NSSize(width: 1280, height: 800); win.contentMinSize = NSSize(width: 900, height: 562.5)
        win.backgroundColor = NSColor(srgbRed: 0.09, green: 0.075, blue: 0.11, alpha: 1); win.appearance = NSAppearance(named: .darkAqua)
        win.isReleasedWhenClosed = false
        web = WKWebView(frame: NSRect(origin: .zero, size: size), configuration: c); web.autoresizingMask = [.width, .height]; web.navigationDelegate = self; page = web
        web.setValue(false, forKey: "drawsBackground")
        win.contentView = web; win.center(); win.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in self.checkAccess() }
        web.loadFileURL(resources().appendingPathComponent("web/index.html"), allowingReadAccessTo: resources().appendingPathComponent("web"))
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
    // Only the app's own page may load in this window.
    @objc(webView:decidePolicyForNavigationAction:decisionHandler:)
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(a.request.url?.isFileURL == true ? .allow : .cancel)
    }

    // ---- messages from the page ----
    func userContentController(_ u: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let b = m.body as? [String: Any], let cmd = b["cmd"] as? String else { return }
        switch cmd {
        case "ready": sendState()
        case "install": install(b["on"] as? [String: Bool] ?? [:])
        case "apply": apply(b["layout"] as? String ?? "")
        case "finished": UserDefaults.standard.set(true, forKey: "setupDone")
        case "settings":
            if b["which"] as? String ?? "ax" == "ax", axState() == "0" { asked = true; waiting = true; askAccessibility(); return }
            let pane = ["ax": "Privacy_Accessibility", "files": "Privacy_FilesAndFolders", "auto": "Privacy_Automation"][b["which"] as? String ?? ""] ?? "Privacy_Accessibility"
            if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") { NSWorkspace.shared.open(u) }
        default: break
        }
    }
    // ---- menu: on, off ----
    @objc func turnOn() { DispatchQueue.global().async { _ = startBar() } }
    @objc func turnOff() { run("/bin/launchctl", ["bootout", "gui/\(getuid())/com.devbar.pro"]) }
    @objc func allowAccess() { if axState() == "0" { asked = false; checkAccess() } else { openAccessibility() } }
    @objc func resetLayout() { try? FileManager.default.removeItem(atPath: DB + "/layout.json"); web.reload() }
    func menu() {
        let m = NSMenu()
        func sub(_ t: String, _ items: [NSMenuItem]) { let i = NSMenuItem(), s = NSMenu(title: t); items.forEach { s.addItem($0) }; i.submenu = s; m.addItem(i) }
        func item(_ t: String, _ a: Selector?, _ k: String = "", _ target: AnyObject? = nil) -> NSMenuItem { let i = NSMenuItem(title: t, action: a, keyEquivalent: k); i.target = target; return i }
        sub("VibeyBar", [item("About VibeyBar", #selector(NSApplication.orderFrontStandardAboutPanel(_:))), .separator(),
            item("Turn VibeyBar On", #selector(turnOn), "", self), item("Turn VibeyBar Off", #selector(turnOff), "", self), item("Accessibility Permission...", #selector(allowAccess), "", self), item("Reset to the Built-in Layout", #selector(resetLayout), "", self), .separator(),
            item("Hide VibeyBar", #selector(NSApplication.hide(_:)), "h"), item("Quit VibeyBar", #selector(NSApplication.terminate(_:)), "q")])
        sub("Edit", [item("Undo", Selector(("undo:")), "z"), item("Cut", #selector(NSText.cut(_:)), "x"), item("Copy", #selector(NSText.copy(_:)), "c"), item("Paste", #selector(NSText.paste(_:)), "v"), item("Select All", #selector(NSText.selectAll(_:)), "a")])
        sub("Window", [item("Minimise", #selector(NSWindow.performMiniaturize(_:)), "m"), item("Close", #selector(NSWindow.performClose(_:)), "w")])
        NSApp.mainMenu = m
    }
}
let app = NSApplication.shared; app.setActivationPolicy(.regular)
let del = App(); app.delegate = del; app.run()
