// DevBar Pro: custom Touch Bar app. Reads the same files as ~/.devbar/devbar and ~/.agent-notify/hook.
import Cocoa
import CoreAudio
import ApplicationServices

let home = NSHomeDirectory()
let DB = home + "/.devbar", AN = home + "/.agent-notify"

func readFile(_ p: String) -> String? {
    guard let s = try? String(contentsOfFile: p, encoding: .utf8) else { return nil }
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines); return t.isEmpty ? nil : t
}
func lines(_ p: String) -> [String] { (readFile(p) ?? "").split(separator: "\n").map(String.init) }
func shOut(_ cmd: String) -> String {
    let t = Process(), p = Pipe(); t.executableURL = URL(fileURLWithPath: "/bin/bash"); t.arguments = ["-c", cmd]
    t.standardOutput = p; t.standardError = FileHandle.nullDevice
    do { try t.run() } catch { return "" }
    let d = p.fileHandleForReading.readDataToEndOfFile(); t.waitUntilExit()
    return (String(data: d, encoding: .utf8) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
}
let logDF: DateFormatter = { let f = DateFormatter(); f.dateFormat = "MM-dd HH:mm:ss"; return f }()
func log(_ s: String) { try? FileHandle.standardError.write(contentsOf: (logDF.string(from: Date()) + " " + s + "\n").data(using: .utf8)!) }
func sh(_ cmd: String) {
    log("run: \(cmd)")
    let t = Process(); t.executableURL = URL(fileURLWithPath: "/bin/bash"); t.arguments = ["-c", cmd]
    t.terminationHandler = { p in if p.terminationStatus != 0 { log("  exit \(p.terminationStatus): \(cmd)") } }
    do { try t.run() } catch { log("  could not start: \(error)") }
}
// Safe to drop into a shell command, whatever the folder or project is called.
func q(_ s: String) -> String { "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'" }
func devbar(_ args: String...) { sh(([DB + "/devbar"] + args).map(q).joined(separator: " ")) }
// Apple's own folder picker: no Automation permission and nothing to quote.
func pickFolder(_ prompt: String, _ done: @escaping (String) -> Void) {
    let p = NSOpenPanel(); p.canChooseDirectories = true; p.canChooseFiles = false; p.message = prompt; p.prompt = "Choose"
    NSApp.activate(ignoringOtherApps: true)
    p.begin { r in if r == .OK, let u = p.url { done(u.path) } }
}
func slug(_ s: String) -> String { String(s.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "_" }) }
// ---------- animation core ----------
func animClock() -> Double { ProcessInfo.processInfo.systemUptime }
var lastTouchAt = -10.0   // never refresh the bar under your finger
final class Weak { weak var v: NSView?; var until: Date; init(_ v: NSView, _ u: Date) { self.v = v; until = u } }
var weakLive: [Weak] = []
func animate(_ v: NSView, _ secs: Double) {
    if let w = weakLive.first(where: { $0.v === v }) { w.until = max(w.until, Date().addingTimeInterval(secs)) } else { weakLive.append(Weak(v, Date().addingTimeInterval(secs))) }
}
func tickLive() { let n = Date(); weakLive.removeAll { $0.v == nil || $0.until < n }; weakLive.forEach { $0.v?.needsDisplay = true } }
func mmss(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }
func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}

// ---------- agent state (same rules as the hook files) ----------
enum Kind { case idle, dozing, thinking, working, approval, done, offline }
struct AgentState: Equatable { var kind: Kind; var title: String; var sub: String; var sprite: String; var time = ""; var proj = "" }

// ChatGPT (Codex) writes every event to ~/.codex/sessions/.../rollout-*.jsonl; its newest lines tell us what it is doing.
var cxCache: (Date, AgentState?) = (.distantPast, nil), cxFile: (Date, String?, Date) = (.distantPast, nil, .distantPast)
let cxISO: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return f }()
var cxBusy = false
func codexState() -> AgentState? {   // never blocks the UI: the log scan runs in the background, callers get the last result
    if !cxBusy, Date().timeIntervalSince(cxCache.0) >= 1.5 {
        cxBusy = true
        DispatchQueue.global(qos: .utility).async { let r = codexStateRaw(); DispatchQueue.main.async { cxCache = (Date(), r); cxBusy = false } }
    }
    return cxCache.1
}
func codexStateRaw() -> AgentState? {
    let fm = FileManager.default, root = home + "/.codex/sessions"
    if Date().timeIntervalSince(cxFile.0) > 10 || cxFile.1 == nil {   // find the most recently written session file
        var best: (String, Date)? = nil
        for e in fm.enumerator(atPath: root)?.allObjects ?? [] {
            guard let f = e as? String, f.hasSuffix(".jsonl") else { continue }
            let p = root + "/" + f
            if let mt = (try? fm.attributesOfItem(atPath: p))?[.modificationDate] as? Date, best == nil || mt > best!.1 { best = (p, mt) }
        }
        cxFile = (Date(), best?.0, best?.1 ?? .distantPast)
    }
    guard let p = cxFile.1 else { return nil }
    let mt = (try? fm.attributesOfItem(atPath: p))?[.modificationDate] as? Date ?? cxFile.2
    guard let h = FileHandle(forReadingAtPath: p) else { return nil }
    let size = (try? h.seekToEnd()) ?? 0, n: UInt64 = min(size, 1_000_000)
    try? h.seek(toOffset: size - n); let data = h.readDataToEndOfFile(); h.closeFile()
    let ls = String(decoding: data, as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: true)
    func ts(_ l: Substring) -> Int? { guard l.hasPrefix("{\"timestamp\":\""), l.count > 40 else { return nil }; return cxISO.date(from: String(l.dropFirst(14).prefix(24))).map { Int($0.timeIntervalSince1970) } }
    var st: (Int, Int?)? = nil, done: (Int, Int?)? = nil, item = "", itemIdx = -1, apr = -1, cwd = ""
    for (i, l) in ls.enumerated() {
        if l.contains("\"type\":\"task_started\"") { st = (i, ts(l)) }
        else if l.contains("\"type\":\"task_complete\"") { done = (i, ts(l)) }
        else if l.contains("approval_request") { apr = i }
        else if let r = l.range(of: "\"item\":{\"type\":\"") { item = String(l[r.upperBound...].prefix(while: { $0 != "\"" })); itemIdx = i }
        if let r = l.range(of: "\"cwd\":\"") { cwd = String(l[r.upperBound...].prefix(while: { $0 != "\"" })) }
    }
    let now = Int(Date().timeIntervalSince1970), age = now - Int(mt.timeIntervalSince1970), g = now % 2, f = now % 3
    let proj = String(((cwd as NSString).lastPathComponent.removingPercentEncoding ?? (cwd as NSString).lastPathComponent).prefix(28))
    let running = (st != nil && (done == nil || st!.0 > done!.0)) || (st == nil && done == nil)
    let t0 = st?.1
    let tm = t0.map { mmss(max(0, now - $0)) } ?? "--:--"
    if running && age < 300 {
        if apr > itemIdx { return AgentState(kind: .approval, title: "Needs approval", sub: "\(tm) · \(proj)", sprite: "alert\(g)", time: tm, proj: proj) }
        let act = item == "CommandExecution" ? "Running" : item == "AgentMessage" ? "Replying" : item == "McpToolCall" ? "Using tool" : item == "ImageView" ? "Viewing" : "Thinking"
        if age < 8 && act != "Thinking" { return AgentState(kind: .working, title: act, sub: "\(tm) · \(proj)", sprite: "coding\(g)", time: tm, proj: proj) }
        return AgentState(kind: .thinking, title: "Thinking", sub: "\(tm) · \(proj)", sprite: "thinking\(f)", time: tm, proj: proj)
    }
    if let d = done, let dt = d.1, now - dt < 15 {
        let took = (st?.1).map { max(0, dt - $0) } ?? 0
        return AgentState(kind: .done, title: "Completed", sub: "took \(mmss(took))", sprite: "done\(g)", time: mmss(took), proj: proj)
    }
    let appUp = NSWorkspace.shared.runningApplications.contains { let n = ($0.localizedName ?? "").lowercased(); return n.contains("codex") || n.contains("chatgpt") }
    if !appUp && age > 900 { return AgentState(kind: .offline, title: "Offline", sub: "app closed", sprite: "sleep\(g)", proj: proj) }
    return AgentState(kind: .idle, title: "Idle", sub: "Ready", sprite: "idle\(f)", proj: proj)
}
// ---------- normal chats in the Claude / ChatGPT desktop apps: a "Stop" button means it is replying. Only button labels are read, never chat text. ----------
var chatMiss: [String: Int] = [:], axWas: Bool?
var chatSince: [String: Date] = [:], chatDone: [String: (Date, Int)] = [:], chatScanning = false
func axAttr(_ e: AXUIElement, _ a: String) -> CFTypeRef? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, a as CFString, &v) == .success ? v : nil }
var chatBtn: [pid_t: AXUIElement] = [:], chatReady = Set<pid_t>()   // only touched by the one running scan
let stopNames: Set<String> = ["stop", "stop response", "stop generating", "stop streaming", "stop answering"]
func isStop(_ e: AXUIElement) -> Bool { ["AXDescription", "AXTitle", "AXHelp"].contains { (axAttr(e, $0) as? String).map { stopNames.contains($0.lowercased()) } ?? false } }
func hasStopButton(_ pid: pid_t) -> Bool? {   // nil = ran out of time, so we do not know
    if let b = chatBtn[pid] { if isStop(b) { return true }; chatBtn[pid] = nil }   // the button we already found is still there: no need to search
    let app = AXUIElementCreateApplication(pid)
    AXUIElementSetMessagingTimeout(app, 0.4)
    if chatReady.insert(pid).inserted { AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue) }   // makes Electron apps readable
    var stack = (axAttr(app, "AXWindows") as? [AXUIElement]) ?? [], n = 0
    let deadline = animClock() + 1.5
    while let e = stack.popLast() {   // last child first: the message box is at the end
        n += 1; if n > 6000 || animClock() > deadline { return nil }
        if axAttr(e, "AXRole") as? String == "AXButton" { if isStop(e) { chatBtn[pid] = e; return true } }
        else if let kids = axAttr(e, "AXChildren") as? [AXUIElement] { stack += kids }
    }
    return false
}
func scanChats() {
    let ax = AXIsProcessTrusted()
    if ax != axWas { axWas = ax; log("accessibility: \(ax ? "allowed" : "not allowed")"); try? (ax ? "1" : "0").write(toFile: "\(DB)/ax", atomically: true, encoding: .utf8) }   // the VibeyBar window reads this
    if FileManager.default.fileExists(atPath: "\(DB)/ax.ask") {   // you pressed Allow in the VibeyBar window: show Apple's own pop-up, which also adds Vibey to the list
        try? FileManager.default.removeItem(atPath: "\(DB)/ax.ask")
        if !ax { log("accessibility: asking"); _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary) }
    }
    guard !chatScanning, !screenAsleep, ax else { return }
    chatScanning = true
    let apps: [(String, pid_t)] = NSWorkspace.shared.runningApplications.compactMap { a in
        switch a.localizedName ?? "" { case "Claude": return ("claude", a.processIdentifier); case "ChatGPT", "Codex": return ("codex", a.processIdentifier); default: return nil }
    }
    DispatchQueue.global(qos: .utility).async {
        var busy = Set<String>(), unsure = Set<String>()
        for (k, p) in apps { switch hasStopButton(p) { case true?: busy.insert(k); case nil: unsure.insert(k); default: break } }
        DispatchQueue.main.async {
            for k in ["claude", "codex"] {
                if busy.contains(k) { chatMiss[k] = 0; if chatSince[k] == nil { chatSince[k] = Date(); log("chat busy: \(k)") } }
                else if unsure.contains(k) { continue }
                else if let s = chatSince[k] { chatMiss[k, default: 0] += 1; if chatMiss[k, default: 0] < 4 { continue }   // Claude hides the button between steps; wait 8 seconds before saying it is done
                    chatDone[k] = (Date(), max(0, Int(Date().timeIntervalSince(s)) - 6)); chatSince[k] = nil; log("chat done: \(k)") }
            }
            chatScanning = false
        }
    }
}
var lastBusy: [String: Date] = [:]
let launchedAt = Date()
// adds normal chats, and dozing (2 min quiet) / asleep (5 min quiet) on top of the raw state
func agentState(_ a: String) -> AgentState {
    var s = baseState(a)
    let now = Date(), i = Int(now.timeIntervalSince1970)
    let quiet = s.kind == .idle || s.kind == .offline
    if quiet || s.kind == .done, let since = chatSince[a] {
        let t = mmss(Int(now.timeIntervalSince(since)))
        s = AgentState(kind: .working, title: "Replying", sub: "\(t) · Chat", sprite: "coding\(i % 2)", time: t)
    } else if quiet, let d = chatDone[a], now.timeIntervalSince(d.0) < 15 {
        s = AgentState(kind: .done, title: "Completed", sub: "took \(mmss(d.1))", sprite: "done\(i % 2)", time: mmss(d.1))
    }
    guard s.kind == .idle || s.kind == .offline else { lastBusy[a] = now; return s }
    let q = now.timeIntervalSince(lastBusy[a] ?? launchedAt)
    if q >= 300 { return AgentState(kind: .offline, title: "Asleep", sub: "zzz", sprite: "sleep0", proj: s.proj) }
    if q >= 120 { return AgentState(kind: .dozing, title: "Dozing", sub: "getting sleepy", sprite: "doze", proj: s.proj) }
    return AgentState(kind: .idle, title: "Idle", sub: "Ready", sprite: "idle\(i % 3)", proj: s.proj)
}
func baseState(_ a: String) -> AgentState {
    if a == "codex", readFile("\(AN)/codex.last") == nil, let c = codexState() { return c }
    let now = Int(Date().timeIntervalSince1970)
    func num(_ f: String) -> Int? { Int((readFile("\(AN)/\(a).\(f)") ?? "").split(separator: " ").first ?? "") }
    let last = num("last") ?? 0, start = num("start"), wait = num("wait")
    let proj = String(((readFile("\(AN)/\(a).proj") ?? "").removingPercentEncoding ?? "").prefix(28))
    let act = readFile("\(AN)/\(a).act") ?? ""
    let f = now % 3, g = now % 2
    if let w = wait, now - last < 1800 { return AgentState(kind: .approval, title: "Needs approval", sub: "\(mmss(now - w)) · \(proj)", sprite: "alert\(g)", time: mmss(now - w), proj: proj) }
    if let s = start, now - last < 900 {
        let t = "\(mmss(now - s)) · \(proj)"
        if now - last < 6, !act.isEmpty {
            let reading = ["Reading", "Searching", "Delegating", "Working"].contains(act)
            return AgentState(kind: .working, title: act, sub: t, sprite: reading ? "thinking\(f)" : "coding\(g)", time: mmss(now - s), proj: proj)
        }
        return AgentState(kind: .thinking, title: "Thinking", sub: t, sprite: "thinking\(f)", time: mmss(now - s), proj: proj)
    }
    if let raw = readFile("\(AN)/\(a).done") {
        let p = raw.split(separator: " ").compactMap { Int($0) }
        if p.count == 2, now - p[0] < 15 { return AgentState(kind: .done, title: "Completed", sub: "took \(mmss(p[1]))", sprite: "done\(g)", time: mmss(p[1]), proj: proj) }
    }
    if now - last > 900 { return AgentState(kind: .offline, title: "Offline", sub: "no session", sprite: "sleep\(g)", proj: proj) }
    return AgentState(kind: .idle, title: "Idle", sub: "Ready", sprite: "idle\(f)", proj: proj)
}

// One text helper for everything: vertically centred in its box, never spills, ends with "…" if too long.
func txt(_ s: String, _ font: NSFont, _ c: NSColor, _ r: NSRect, _ al: NSTextAlignment = .left) {
    let ps = NSMutableParagraphStyle(); ps.lineBreakMode = .byTruncatingTail; ps.alignment = al
    let h = ceil(font.ascender - font.descender + font.leading)
    NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: c, .paragraphStyle: ps])
        .draw(in: NSRect(x: r.minX, y: r.midY - h / 2, width: r.width, height: h))
}
// ---------- usage (only where a real, supported source exists: Codex via `codex app-server`) ----------
struct Usage {
    var s: Int?
    var sr: Int
    var w: Int?
    var wr: Int
    init(s: Int?, sr: Int, w: Int?, wr: Int) { self.s = s; self.sr = sr; self.w = w; self.wr = wr }
}
func usage(_ a: String) -> Usage? {
    guard let raw = readFile("\(DB)/usage.\(a)") else { return nil }
    let p = raw.split(separator: "|", omittingEmptySubsequences: false).map { Int($0) }
    func at(_ i: Int) -> Int? { i < p.count ? p[i] : nil }
    let nowT = Int(Date().timeIntervalSince1970)
    func live(_ v: Int?, _ r: Int?) -> Int? { guard let v = v else { return nil }; if let r = r, r > 0, r < nowT { return 0 }; return min(v, 100) }   // a window that already reset is back to 0
    let u = Usage(s: live(at(0), at(1)), sr: at(1) ?? 0, w: live(at(2), at(3)), wr: at(3) ?? 0)
    return (u.s == nil && u.w == nil) ? nil : u
}
var lastCodexLine = ""
func fetchCodexUsage() {
    DispatchQueue.global().async {
        guard FileManager.default.fileExists(atPath: home + "/.codex") else { return }
        let t = Process(), inp = Pipe(), out = Pipe()
        t.executableURL = URL(fileURLWithPath: "/bin/zsh")
        t.arguments = ["-lc", "c=$(command -v codex || echo /opt/homebrew/bin/codex); exec \"$c\" app-server"]
        t.standardInput = inp; t.standardOutput = out; t.standardError = FileHandle.nullDevice
        do { try t.run() } catch { log("codex usage: cannot start"); return }
        DispatchQueue.global().asyncAfter(deadline: .now() + 25) { if t.isRunning { t.terminate() } }
        func send(_ x: String) { try? inp.fileHandleForWriting.write(contentsOf: (x + "\n").data(using: .utf8)!) }
        send(#"{"method":"initialize","id":0,"params":{"clientInfo":{"name":"devbar","title":"DevBar","version":"1.0"}}}"#)
        send(#"{"method":"initialized","params":{}}"#)
        send(#"{"method":"account/rateLimits/read","id":1}"#)
        var buf = Data()
        while true {
            let d = out.fileHandleForReading.availableData
            if d.isEmpty { log("codex usage: no answer"); return }
            buf.append(d)
            while let nl = buf.firstIndex(of: 10) {
                let line = buf.subdata(in: buf.startIndex..<nl); buf.removeSubrange(buf.startIndex...nl)
                guard let j = try? JSONSerialization.jsonObject(with: line) as? [String: Any], (j["id"] as? NSNumber)?.intValue == 1 else { continue }
                let res = j["result"] as? [String: Any] ?? [:]
                let rl = res["rateLimits"] as? [String: Any] ?? res
                func win(_ k: String) -> String {
                    guard let w = rl[k] as? [String: Any], let u = (w["usedPercent"] as? NSNumber)?.doubleValue else { return "-|-" }
                    return "\(Int(u.rounded()))|\((w["resetsAt"] as? NSNumber)?.intValue ?? 0)"
                }
                let outS = win("primary") + "|" + win("secondary")
                if outS == "-|-|-|-" { log("codex usage: unexpected reply: \(String(data: line, encoding: .utf8) ?? "")") }
                else { try? outS.write(toFile: "\(DB)/usage.codex", atomically: true, encoding: .utf8); let pc = outS.split(separator: "|").enumerated().filter { $0.offset % 2 == 0 }.map { String($0.element) }.joined(separator: "|"); if pc != lastCodexLine { lastCodexLine = pc; log("codex usage: \(outS)") } }
                t.terminate(); return
            }
        }
    }
}
func usageColor(_ pct: Int) -> UInt32 { pct < 50 ? 0x30D158 : pct < 75 ? 0xFFD60A : pct < 90 ? 0xFF9F0A : 0xFF453A }
func resetText(_ t: Int) -> String {
    let d = t - Int(Date().timeIntervalSince1970); if t == 0 || d <= 0 { return "" }
    return d >= 86400 ? "\(d / 86400)d \(d % 86400 / 3600)h" : "\(d / 3600)h \(d % 3600 / 60)m"
}
// ---------- own system controls (this bar covers Apple's Control Strip, so brightness/volume/media are drawn here) ----------
let dsLib = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
func getBrightness() -> CGFloat {
    guard let h = dsLib, let f = dlsym(h, "DisplayServicesGetBrightness") else { return 0.5 }
    typealias G = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
    var v: Float = 0.5; _ = unsafeBitCast(f, to: G.self)(CGMainDisplayID(), &v); return CGFloat(v)
}
func setBrightness(_ v: CGFloat) {
    guard let h = dsLib, let f = dlsym(h, "DisplayServicesSetBrightness") else { return }
    typealias S = @convention(c) (UInt32, Float) -> Int32
    _ = unsafeBitCast(f, to: S.self)(CGMainDisplayID(), Float(v))
}
func outDev() -> AudioDeviceID {
    var d = AudioDeviceID(0), sz = UInt32(MemoryLayout<AudioDeviceID>.size)
    var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &sz, &d); return d
}
func vmvc() -> AudioObjectPropertyAddress { AudioObjectPropertyAddress(mSelector: 0x766D7663, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain) }  // 'vmvc' virtual main volume
func getVolume() -> CGFloat {
    let d = outDev(); var a = vmvc(); var v: Float32 = 0, sz = UInt32(4)
    if AudioObjectHasProperty(d, &a), AudioObjectGetPropertyData(d, &a, 0, nil, &sz, &v) == 0 { return CGFloat(v) }
    return CGFloat(Int(shOut("osascript -e 'output volume of (get volume settings)'")) ?? 50) / 100
}
var lastVol = Date.distantPast
func setVolume(_ v: CGFloat, force: Bool) {
    let d = outDev(); var a = vmvc(); var f = Float32(min(1, max(0, v)))
    if f > 0 { var m = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
        if AudioObjectHasProperty(d, &m) { var z: UInt32 = 0; AudioObjectSetPropertyData(d, &m, 0, nil, 4, &z) } }
    if AudioObjectHasProperty(d, &a), AudioObjectSetPropertyData(d, &a, 0, nil, 4, &f) == 0 { return }
    guard force || Date().timeIntervalSince(lastVol) > 0.12 else { return }; lastVol = Date()
    let t = Process(); t.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    t.arguments = ["-e", "set volume output volume \(Int((f * 100).rounded()))", "-e", "set volume without output muted"]
    try? t.run()
}
func mediaKey(_ k: Int) {
    for down in [true, false] {
        let flags = down ? 0xA00 : 0xB00
        NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(flags)), timestamp: 0,
                           windowNumber: 0, context: nil, subtype: 8, data1: (k << 16) | flags, data2: -1)?.cgEvent?.post(tap: .cghidEventTap)
    }
}
final class SliderView: NSView {
    let lowSym: String, highSym: String, w: CGFloat, onChange: (CGFloat, Bool) -> Void
    var value: CGFloat { didSet { needsDisplay = true } }
    init(low: String, high: String, value: CGFloat, width: CGFloat, onChange: @escaping (CGFloat, Bool) -> Void) {
        lowSym = low; highSym = high; self.value = value; w = width; self.onChange = onChange
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 30)); wantsLayer = true; allowedTouchTypes = .direct; wantsRestingTouches = true
    }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: w, height: 30) }
    let pad: CGFloat = 46
    var disp: CGFloat = -1, vel: CGFloat = 0, knob: CGFloat = 1, touching = false
    func upd(_ e: NSEvent, final: Bool) {
        guard let t = e.touches(matching: .touching, in: self).first ?? e.touches(matching: .ended, in: self).first else { return }
        value = min(1, max(0, (t.location(in: self).x - pad) / (bounds.width - 2 * pad))); onChange(value, final)
    }
    override func touchesBegan(with e: NSEvent) { lastTouchAt = animClock(); touching = true; upd(e, final: false) }
    override func touchesMoved(with e: NSEvent) { lastTouchAt = animClock(); upd(e, final: false) }
    override func touchesEnded(with e: NSEvent) { touching = false; upd(e, final: true); needsDisplay = true }
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds
        if let i = sym(lowSym) { i.draw(in: NSRect(x: 8, y: 5, width: 22, height: 20)) }
        if let i = sym(highSym) { i.draw(in: NSRect(x: r.maxX - 34, y: 4, width: 26, height: 22)) }
        let tr = NSRect(x: pad, y: 8, width: r.width - 2 * pad, height: 14)
        color(0x3A3A3E).setFill(); NSBezierPath(roundedRect: tr, xRadius: 7, yRadius: 7).fill()
        if disp < 0 { disp = value }
        vel += (value - disp) * 0.38; vel *= 0.70; disp += vel
        let tk: CGFloat = touching ? 1.25 : 1; knob += (tk - knob) * 0.3
        if abs(vel) > 0.0008 || abs(value - disp) > 0.0008 || abs(tk - knob) > 0.01 { animate(self, 0.1) }
        let kx = tr.minX + tr.width * min(1.04, max(-0.04, disp))
        color(0xBDBDC3).setFill(); NSBezierPath(roundedRect: NSRect(x: tr.minX, y: tr.minY, width: max(14, kx - tr.minX), height: 14), xRadius: 7, yRadius: 7).fill()
        let kd = 28 * knob; NSColor.white.setFill(); NSBezierPath(ovalIn: NSRect(x: kx - kd / 2, y: 15 - kd / 2, width: kd, height: kd)).fill()
    }
}
// The whole right side of the main bar is ONE view, so its width is exactly what is drawn (no hidden gaps, nothing pushed off the end).
struct SIt {
    var w: CGFloat
    var gap: CGFloat = 4
    var sep = false
    var label = ""
    var bg: UInt32 = 0x1C1C1E
    var dot: UInt32? = nil
    var ring: UInt32? = nil
    var bold = false
    var subs: [(img: NSImage?, fn: () -> Void)] = []
}
final class Strip: NSView {
    let its: [SIt]; var last = Date.distantPast
    var bud: CGFloat? = nil, off: CGFloat = 0, startX: CGFloat = 0, startOff: CGFloat = 0, moved = false, pressedIdx: Int? = nil
    static func natural(_ it: SIt, _ pad: CGFloat) -> CGFloat {
        if it.sep || it.label.isEmpty { return it.w }
        let tw = (it.label as NSString).size(withAttributes: [.font: Strip.font(it.bold)]).width
        return 2 * pad + (it.subs.first?.img != nil ? 31 : 0) + ceil(tw)
    }
    static func font(_ bold: Bool) -> NSFont { NSFont.systemFont(ofSize: bold ? 12.5 : 11, weight: bold ? .bold : .medium) }
    // Sizes labelled buttons to their text, squeezes the padding if it would not fit, then spreads what is left as even gaps (like the reference).
    static func fitted(_ src: [SIt], budget: CGFloat) -> [SIt] {
        var its = src
        func natural(_ it: SIt, _ pad: CGFloat) -> CGFloat {
            let tw = (it.label as NSString).size(withAttributes: [.font: Strip.font(it.bold)]).width
            return 2 * pad + (it.subs.first?.img != nil ? 31 : 0) + ceil(tw)
        }
        var pad: CGFloat = 16
        while pad > 4 {
            var total: CGFloat = 0
            for it in its { total += (it.sep || it.label.isEmpty) ? it.w : natural(it, pad) }
            if total + CGFloat(max(0, its.count - 1)) * 6 <= budget { break }
            pad -= 1
        }
        for i in its.indices where !its[i].sep && !its[i].label.isEmpty { its[i].w = natural(its[i], pad) }
        let total = its.reduce(CGFloat(0)) { $0 + $1.w }
        let g = max(5, min(18, (budget - total) / CGFloat(max(1, its.count - 1))))
        for i in its.indices { its[i].gap = g }
        return its
    }
    init(_ its: [SIt], budget: CGFloat? = nil) {
        if let bd = budget { self.its = Strip.fitted(its, budget: bd); bud = bd } else { self.its = its }
        super.init(frame: NSRect(x: 0, y: 0, width: 10, height: 30)); wantsLayer = true
        let g = NSClickGestureRecognizer(target: self, action: #selector(clicked(_:)))
        g.allowedTouchTypes = .direct; addGestureRecognizer(g); allowedTouchTypes = .direct
    }
    required init?(coder: NSCoder) { fatalError() }
    var total: CGFloat { its.reduce(0) { $0 + $1.w + $1.gap } - (its.last?.gap ?? 0) }
    var scrolls: Bool { if let b = bud { return total > b + 0.5 }; return false }
    override var intrinsicContentSize: NSSize { NSSize(width: scrolls ? bud! : total, height: 30) }
    @objc func clicked(_ g: NSClickGestureRecognizer) { if !moved { fire(g.location(in: self).x + off) } }
    func index(at x: CGFloat) -> Int? {
        var cx: CGFloat = 0
        for (n, it) in its.enumerated() { if x >= cx - 4 && x <= cx + it.w + min(4, it.gap / 2) { return (it.sep || it.subs.isEmpty) ? nil : n }; cx += it.w + it.gap }
        return nil
    }
    override func touchesBegan(with e: NSEvent) { lastTouchAt = animClock(); if let t = e.touches(matching: .began, in: self).first { startX = t.location(in: self).x; startOff = off; moved = false; pressedIdx = index(at: startX + off); needsDisplay = true } }
    override func touchesCancelled(with e: NSEvent) { pressedIdx = nil; needsDisplay = true }
    override func touchesMoved(with e: NSEvent) { lastTouchAt = animClock();
        guard scrolls, let t = e.touches(matching: .touching, in: self).first else { return }
        let dx = t.location(in: self).x - startX
        if abs(dx) > 6 { moved = true; pressedIdx = nil }
        if moved { off = min(max(0, startOff - dx), total - bud!); needsDisplay = true }
    }
    override func touchesEnded(with e: NSEvent) {
        pressedIdx = nil; needsDisplay = true
        if let t = e.touches(matching: .ended, in: self).first, !moved { fire(t.location(in: self).x + off) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.moved = false }
    }
    func fire(_ x: CGFloat) {
        guard Date().timeIntervalSince(last) > 0.35 else { return }
        var cx: CGFloat = 0
        for (n, it) in its.enumerated() {
            if x >= cx - 4 && x <= cx + it.w + min(4, it.gap / 2) {
                if it.sep || it.subs.isEmpty { return }
                let k = min(it.subs.count - 1, max(0, Int((x - cx) / (it.w / CGFloat(it.subs.count)))))
                last = Date(); log("tap strip \(n).\(k) \(it.label)"); it.subs[k].fn(); return
            }
            cx += it.w + it.gap
        }
    }
    func fit(_ img: NSImage, _ box: NSRect) {
        NSGraphicsContext.current?.imageInterpolation = .high
        img.draw(in: iconRect(img, in: box))
    }
    override func draw(_ dirtyRect: NSRect) {
        var cx: CGFloat = -off
        for (idx, it) in its.enumerated() {
            let r = NSRect(x: cx, y: 0, width: it.w, height: 30)
            if it.sep { NSColor(white: 1, alpha: 0.35).setFill(); NSRect(x: r.midX - 0.5, y: 4, width: 1, height: 22).fill() }
            else {
                let rr = NSBezierPath(roundedRect: r.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8)
                color(it.bg).setFill(); rr.fill()
                if let c = it.ring { color(c).setStroke(); rr.lineWidth = 1.5; rr.stroke() }
                if !it.label.isEmpty, let s0 = it.subs.first {
                    let f = Strip.font(it.bold), hasImg = s0.img != nil, iw: CGFloat = hasImg ? 31 : 0
                    let tw = min(it.w - 12 - iw, (it.label as NSString).size(withAttributes: [.font: f]).width)
                    let x0 = r.minX + (it.w - (iw + tw)) / 2
                    if let i = s0.img { fit(i, NSRect(x: x0, y: 1.5, width: 27, height: 27)) }
                    txt(it.label, f, .white, NSRect(x: x0 + iw, y: it.dot != nil ? 8 : 0, width: tw + 2, height: it.dot != nil ? 22 : 30))
                    if let d = it.dot { color(d).setFill(); NSBezierPath(ovalIn: NSRect(x: x0 + iw, y: 4, width: 5, height: 5)).fill() }
                } else {
                    let n = max(1, it.subs.count), sw = it.w / CGFloat(n)
                    for (k, sub) in it.subs.enumerated() { if let i = sub.img { fit(i, NSRect(x: r.minX + CGFloat(k) * sw, y: 0, width: sw, height: 30)) } }
                }
            }
            cx += it.w + it.gap
        }
    }
}
// Several round-cornered icon buttons in one view (keeps the bar's width under control).
final class IconGroup: NSView {
    let its: [(img: NSImage?, fn: () -> Void)], iw: CGFloat, gap: CGFloat, joined: Bool
    var down: Int? { didSet { needsDisplay = true } }
    var last = Date.distantPast
    init(_ its: [(img: NSImage?, fn: () -> Void)], itemWidth: CGFloat, gap: CGFloat = 5, joined: Bool = false) {
        self.its = its; iw = itemWidth; self.gap = joined ? 0 : gap; self.joined = joined
        super.init(frame: NSRect(x: 0, y: 0, width: 10, height: 30)); wantsLayer = true
        let g = NSClickGestureRecognizer(target: self, action: #selector(clicked(_:)))
        g.allowedTouchTypes = .direct; addGestureRecognizer(g); allowedTouchTypes = .direct
    }
    required init?(coder: NSCoder) { fatalError() }
    var total: CGFloat { CGFloat(its.count) * iw + self.gap * CGFloat(max(0, its.count - 1)) }
    override var intrinsicContentSize: NSSize { NSSize(width: total, height: 30) }
    func index(_ x: CGFloat) -> Int? { let i = Int(x / (iw + gap)); return (x >= 0 && i < its.count) ? i : nil }
    @objc func clicked(_ g: NSClickGestureRecognizer) { fire(g.location(in: self).x) }
    func fire(_ x: CGFloat) {
        guard Date().timeIntervalSince(last) > 0.35, let i = index(x) else { return }
        last = Date(); log("tap group item \(i)"); its[i].fn()
    }
    override func touchesEnded(with e: NSEvent) { if let t = e.touches(matching: .ended, in: self).first { fire(t.location(in: self).x) } }
    override func draw(_ dirtyRect: NSRect) {
        if joined { color(0x1C1C1E).setFill(); NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8).fill() }
        for (i, it) in its.enumerated() {
            let r = NSRect(x: CGFloat(i) * (iw + gap), y: 0, width: iw, height: 30)
            if !joined { color(0x1C1C1E).setFill(); NSBezierPath(roundedRect: r.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8).fill() }
            if let img = it.img {
                NSGraphicsContext.current?.imageInterpolation = .high
                img.draw(in: iconRect(img, in: r))
            }
        }
    }
}

// ---------- Vibey ----------
// He is moved by Core Animation, not redrawn by us, so he stays smooth even while this app is busy or macOS makes it wait.
func raster(_ w: CGFloat, _ h: CGFloat, _ draw: () -> Void) -> CGImage? {   // a small picture at Touch Bar sharpness
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(w * 2), pixelsHigh: Int(h * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
    NSGraphicsContext.saveGraphicsState(); defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); NSGraphicsContext.current?.imageInterpolation = .high
    let tf = NSAffineTransform(); tf.scale(by: 2); tf.concat(); draw(); return rep.cgImage
}
func plainLayer(_ r: CGRect) -> CALayer {   // no surprise fades when we change something
    let l = CALayer(); l.frame = r; l.contentsScale = 2; l.contentsGravity = .resizeAspect
    l.actions = ["contents": NSNull(), "position": NSNull(), "bounds": NSNull(), "opacity": NSNull(), "sublayers": NSNull(), "hidden": NSNull(), "backgroundColor": NSNull(), "borderColor": NSNull(), "onOrderIn": NSNull(), "onOrderOut": NSNull()]
    return l
}
func loop(_ path: String, _ values: [Double], _ secs: Double, offset: Double = 0, add: Bool = true) -> CAKeyframeAnimation {
    let a = CAKeyframeAnimation(keyPath: path); a.values = values.map { NSNumber(value: $0) }; a.duration = secs; a.repeatCount = .infinity
    a.isAdditive = add; a.timeOffset = offset; a.isRemovedOnCompletion = false; return a
}
func curve(_ f: (Double) -> Double) -> [Double] { (0...32).map { f(Double($0) / 32 * 2 * Double.pi) } }   // one full turn, starts and ends in the same place
final class Vibey {
    static var pics: [String: CGImage] = [:]
    static let badgeNames = ["Reading": "doc.text.fill", "Searching": "magnifyingglass", "Editing": "pencil", "Running": "terminal.fill", "Testing": "checkmark.seal.fill", "Building": "gearshape.fill", "Delegating": "person.2.fill", "Replying": "bubble.left.fill", "Using tool": "wrench.fill", "Viewing": "photo.fill", "Working": "sparkles"]
    let agent: String, accent: UInt32, root = plainLayer(CGRect(x: 0, y: 0, width: 28, height: 28)), body = plainLayer(CGRect(x: 0, y: 0, width: 28, height: 28)), fx = plainLayer(CGRect(x: 0, y: 0, width: 28, height: 28))
    var key = "", kind = Kind.offline
    init(agent: String, accent: UInt32) { self.agent = agent; self.accent = accent; root.addSublayer(body); root.addSublayer(fx) }
    func pic(_ k: String) -> CGImage? {
        let id = "\(agent)/\(k)"; if let i = Vibey.pics[id] { return i }
        guard let i = NSImage(contentsOfFile: "\(DB)/sprites/\(id).png")?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        Vibey.pics[id] = i; return i
    }
    func frames(_ list: [(String, Double)]) {
        let imgs = list.compactMap { f in pic(f.0).map { ($0, f.1) } }; guard let first = imgs.first else { return }
        body.contents = first.0
        let total = imgs.reduce(0) { $0 + $1.1 }; var t = 0.0, times: [NSNumber] = [0]
        for i in imgs { t += i.1; times.append(NSNumber(value: min(1, t / total))) }
        let a = CAKeyframeAnimation(keyPath: "contents"); a.values = imgs.map { $0.0 }; a.keyTimes = times; a.calculationMode = .discrete
        a.duration = total; a.repeatCount = .infinity; a.isRemovedOnCompletion = false; body.add(a, forKey: "frames")
    }
    func move(_ axis: String, _ v: [Double], _ secs: Double) { body.add(loop("position.\(axis)", v, secs), forKey: "move" + axis) }
    func show(_ s: AgentState, in v: NSView, x: CGFloat) {
        guard let host = v.layer else { return }
        if root.superlayer !== host { host.addSublayer(root) }
        root.frame = CGRect(x: x, y: 1, width: 28, height: 28)
        let k = "\(s.kind) \(s.title)"
        if k == key, body.animation(forKey: "frames") != nil { return }          // already doing it
        let rest = CGPoint(x: 14, y: 14), from = body.presentation()?.position ?? rest, again = k == key
        let wake = !again && (kind == .dozing || kind == .offline) && !key.isEmpty && s.kind != .dozing && s.kind != .offline && s.kind != .idle
        key = k; kind = s.kind
        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }
        body.removeAllAnimations(); body.position = rest; fx.sublayers?.forEach { $0.removeFromSuperlayer() }
        if !again, abs(from.x - rest.x) + abs(from.y - rest.y) > 0.3 {           // glide out of the last movement
            let g = CABasicAnimation(keyPath: "position"); g.fromValue = NSValue(point: NSPoint(x: from.x - rest.x, y: from.y - rest.y)); g.toValue = NSValue(point: .zero)
            g.isAdditive = true; g.duration = 0.4; g.timingFunction = CAMediaTimingFunction(name: .easeOut); body.add(g, forKey: "glide")
        }
        switch s.kind {
        case .working:
            let look = s.sprite.hasPrefix("thinking")
            frames(look ? [("thinking0", 0.9), ("thinking1", 0.7), ("thinking2", 0.9)] : [("coding0", 0.17), ("coding1", 0.17), ("coding0", 0.17), ("coding1", 0.17), ("coding0", 0.17), ("coding1", 0.45)])
            switch s.title {
            case "Reading", "Searching": move("x", curve { sin($0) * 3 }, 2.6)
            case "Editing": move("y", curve { abs(sin($0)) * 0.9 }, 1.3)
            case "Replying": move("y", curve { abs(sin($0)) * 2 }, 1.3)
            default: move("x", curve { sin($0) * 4 }, 3.2); move("y", curve { abs(sin($0)) * 1.2 }, 0.8)
            }
            badge(s.title)
        case .thinking:
            frames([("thinking0", 1.1), ("thinking1", 0.8), ("thinking2", 1.1)]); move("y", curve { sin($0) * 1.2 }, 3.2)
            for i in 0..<3 {
                let d = plainLayer(CGRect(x: 8 + CGFloat(i) * 5, y: 24, width: 2.6, height: 2.6)); d.cornerRadius = 1.3; d.backgroundColor = NSColor.white.cgColor; d.opacity = 0.25
                d.add(loop("opacity", [0.25, 1, 0.25, 0.25], 1.5, offset: 1.5 - Double(i) * 0.25, add: false), forKey: "o"); fx.addSublayer(d)
            }
        case .approval:   // two quick shakes, then a pause, so it asks for you without buzzing
            frames([("alert0", 0.4), ("alert1", 0.4)])
            move("x", (0...48).map { $0 < 16 ? sin(Double($0) / 16 * 4 * Double.pi) * 2 : 0 }, 1.8)
        case .done:
            frames([("done0", 0.3), ("done1", 0.3)]); move("y", curve { abs(sin($0)) * 4 }, 1.2)
            let cs: [UInt32] = [0xFF453A, 0xFFD60A, 0x30D158, 0x64D2FF, 0xBF5AF2, 0xFF9F0A]
            for i in 0..<6 {
                let c = plainLayer(CGRect(x: -2 + CGFloat(i) * 6, y: 24, width: 2.6, height: 2.6)); c.backgroundColor = color(cs[i]).cgColor; c.opacity = 0
                c.add(loop("position.y", [0, -20], 1.1, offset: Double(i) * 0.31), forKey: "y"); c.add(loop("opacity", [1, 0], 1.1, offset: Double(i) * 0.31, add: false), forKey: "o"); fx.addSublayer(c)
            }
        case .dozing: frames([("sleep0", 3.4), ("idle2", 0.25), ("idle0", 0.7), ("idle2", 0.25)]); move("y", curve { -pow(abs(sin($0)), 3) * 2 }, 7.8)
        case .offline: frames([("sleep0", 1.4), ("sleep1", 1.4)]); move("y", curve { sin($0) * 0.6 }, 4.4)
        default: frames([("idle0", 3.1), ("idle2", 0.13), ("idle0", 2.2), ("idle2", 0.12), ("idle0", 0.16), ("idle2", 0.12)]); move("y", curve { sin($0) * 0.8 }, 4.2)   // quick blinks
        }
        if wake {
            let h = CAKeyframeAnimation(keyPath: "position.y"); h.values = [0, 5, 0, 2.5, 0]; h.duration = 0.8; h.isAdditive = true; body.add(h, forKey: "hop")
        }
    }
    func badge(_ title: String) {
        guard let n = Vibey.badgeNames[title] else { return }
        let id = "badge \(n) \(accent)"
        if Vibey.pics[id] == nil, let i = symc(n, color(accent)), i.size.width > 0 {
            let k = 10 / max(i.size.width, i.size.height), w = i.size.width * k, h = i.size.height * k
            Vibey.pics[id] = raster(12, 12) { i.draw(in: NSRect(x: 6 - w / 2, y: 6 - h / 2, width: w, height: h)) }
        }
        let b = plainLayer(CGRect(x: 24, y: 15, width: 12, height: 12)); b.contents = Vibey.pics[id]; fx.addSublayer(b)
        switch title {
        case "Searching": b.add(loop("position.x", curve { sin($0) * 1.6 }, 1.6), forKey: "x"); b.add(loop("position.y", curve { sin($0) * 1.6 }, 1.6, offset: 0.4), forKey: "y")
        case "Editing": b.add(loop("position.x", curve { sin($0) * 1.4 }, 0.9), forKey: "x")
        case "Running": b.add(loop("opacity", [1, 0.45, 1], 1.4, add: false), forKey: "o")
        case "Building": b.add(loop("transform.rotation.z", [0, -2 * Double.pi], 2.4, add: false), forKey: "r")
        case "Using tool": b.add(loop("transform.rotation.z", curve { sin($0) * 0.45 }, 1.2, add: false), forKey: "r")
        default: b.add(loop("position.y", curve { sin($0) * 1.2 }, 1.8), forKey: "y")
        }
    }
}

// ---------- the Claude / Codex card ----------
final class CardView: NSView {
    let agent: String, name: String, base: UInt32, accent: UInt32
    var st: AgentState, tick = 0, us: Usage? = nil
    var pressed = false { didSet { needsDisplay = true } }
    var changedAt = -10.0
    lazy var vibey = Vibey(agent: agent, accent: accent)
    let glow = plainLayer(.zero), track = plainLayer(.zero), fill = plainLayer(.zero), shine = plainLayer(.zero)
    var lineKey = ""
    init(agent: String, name: String, base: UInt32, accent: UInt32) {
        self.agent = agent; self.name = name; self.base = base; self.accent = accent
        st = agentState(agent); us = usage(agent)
        super.init(frame: NSRect(x: 0, y: 0, width: 200, height: 30))
        wantsLayer = true
        let g = NSClickGestureRecognizer(target: self, action: #selector(tap))
        g.allowedTouchTypes = .direct; addGestureRecognizer(g); allowedTouchTypes = .direct
    }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: w, height: 30) }
    lazy var appImg: NSImage? = appIcon(agent == "claude" ? "Claude" : "ChatGPT")
    var w: CGFloat = 200 { didSet { invalidateIntrinsicContentSize() } }
    var onTap: (() -> Void)?, onHold: (() -> Void)?, lastTap = Date.distantPast, holdWork: DispatchWorkItem?, holdFired = false, downX: CGFloat = 999
    @objc func tap() {
        guard !holdFired, Date().timeIntervalSince(lastTap) > 0.4 else { return }; lastTap = Date()
        if downX < 40, let h = onHold { holdWork?.cancel(); log("icon tap \(agent)"); h(); return }
        log("tap card \(agent)"); if let f = onTap { f() } else { sh("\(DB)/devbar ai \(agent)") }
    }
    override func touchesBegan(with event: NSEvent) { lastTouchAt = animClock();
        pressed = true; downX = event.touches(matching: .any, in: self).first?.location(in: self).x ?? 999
        holdFired = false; holdWork?.cancel()
        let w = DispatchWorkItem { [weak self] in guard let s = self else { return }; s.holdFired = true; s.lastTap = Date(); log("hold card \(s.agent)"); s.onHold?() }
        holdWork = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: w)
    }
    override func touchesCancelled(with event: NSEvent) { pressed = false; holdWork?.cancel() }
    override func touchesEnded(with event: NSEvent) {
        pressed = false; holdWork?.cancel()
        if downX < 40, !holdFired, Date().timeIntervalSince(lastTap) > 0.4 { lastTap = Date(); log("icon tap \(agent)"); onHold?(); return }   // tap the logo = open the menu
        tap()
    }
    var busy: Bool { st.kind == .working || st.kind == .thinking }
    func refresh() {
        var n = agentState(agent); tick += 1; us = usage(agent)
        let t = animClock(), nBusy = n.kind == .working || n.kind == .thinking
        // Claude flips between "Thinking" and "Editing" every few seconds. Hold each one a moment so Vibey does not twitch.
        if busy, nBusy, n.kind != st.kind || n.title != st.title, t - changedAt < 2.5 { let time = n.time, sub = n.sub; n = st; n.time = time; n.sub = sub }
        if n.kind != st.kind || n.title != st.title {
            if n.kind != st.kind, !(busy && nBusy), n.kind != .dozing, n.kind != .offline, n.kind != .approval { flash() }
            changedAt = t
        }
        st = n; needsDisplay = true; sync()
    }
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); if window != nil { sync() } }
    override func layout() { super.layout(); sync() }
    func flash() {   // one soft pulse around the card
        guard st.kind != .approval else { return }
        glow.borderColor = color(accent).cgColor
        let a = CABasicAnimation(keyPath: "opacity"); a.fromValue = 0.9; a.toValue = 0; a.duration = 0.7; a.timingFunction = CAMediaTimingFunction(name: .easeOut); glow.add(a, forKey: "flash")
    }
    // Everything that moves lives in layers; draw() below only paints the still parts.
    func sync() {
        guard let host = layer, bounds.width > 120 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }
        if glow.superlayer !== host { host.addSublayer(track); track.addSublayer(fill); fill.addSublayer(shine); host.addSublayer(glow); glow.opacity = 0; glow.borderWidth = 1.8; glow.cornerRadius = 9; track.masksToBounds = true; track.cornerRadius = 1.75; fill.masksToBounds = true; fill.cornerRadius = 1.75; shine.backgroundColor = color(0xFFFFFF, 0.5).cgColor }
        vibey.show(st, in: self, x: bounds.width - 78)
        glow.frame = bounds
        if st.kind == .approval {
            if glow.animation(forKey: "pulse") == nil { glow.borderColor = color(0xF5B301).cgColor; glow.opacity = 1; glow.add(loop("opacity", [0.45, 1, 0.45], 1.4, add: false), forKey: "pulse") }
        } else if glow.animation(forKey: "pulse") != nil { glow.removeAnimation(forKey: "pulse"); glow.opacity = 0 }
        // the line: usage when we have it, otherwise live activity
        let tr = CGRect(x: 36, y: 2, width: bounds.width - 116, height: 3.5); track.frame = tr
        let dot: UInt32 = { switch st.kind { case .approval: return 0xF5B301; case .done: return 0x30D158; case .working: return accent; case .thinking: return 0x64D2FF; default: return 0x8E8E93 } }()
        var w: CGFloat = 0, c = dot
        if let p = us?.s { w = tr.width * CGFloat(p) / 100; c = agent == "claude" ? 0x30D158 : accent }
        else if busy { w = tr.width * 0.35 } else if st.kind == .approval || st.kind == .done { w = tr.width }
        fill.backgroundColor = color(c).cgColor; fill.frame = CGRect(x: 0, y: 0, width: w, height: 3.5); shine.frame = CGRect(x: -14, y: 0, width: 12, height: 3.5)
        let lk = "\(busy) \(us?.s == nil) \(Int(w))"
        if lk != lineKey || (busy && w > 0 && shine.animation(forKey: "go") == nil) {
            lineKey = lk; shine.removeAllAnimations(); fill.removeAllAnimations()
            if busy, w > 0 {
                shine.add(loop("position.x", [0, Double(w) + 28], max(1.2, Double(w) / 50)), forKey: "go")
                if us?.s == nil { let far = Double(tr.width - w); fill.add(loop("position.x", curve { (1 - cos($0)) / 2 * far }, 2.4), forKey: "sweep") }
            }
        }
    }
    override func draw(_ dirtyRect: NSRect) {
        lastCardDraw = animClock()
        let r = bounds
        NSGraphicsContext.saveGraphicsState(); defer { NSGraphicsContext.restoreGraphicsState() }
        let path = NSBezierPath(roundedRect: r, xRadius: 9, yRadius: 9)
        var top = color(base, 0.55), bottom = color(0x101012)
        if st.kind == .approval { top = color(0x4A3508) }
        if st.kind == .done { top = color(0x0E3B22) }
        NSGradient(starting: top, ending: bottom)?.draw(in: path, angle: -90)
        if pressed { color(0xFFFFFF, 0.14).setFill(); path.fill() }
        // app icon (left); Vibey (right) is a layer
        NSGraphicsContext.current?.imageInterpolation = .high
        if let i = appImg { i.draw(in: NSRect(x: 6, y: 3, width: 24, height: 24)) }
        else if let i = symc(agent == "claude" ? "sparkle" : "bubble.left.fill", color(accent)) { i.draw(in: NSRect(x: 8, y: 6, width: 20, height: 18)) }
        let dot: UInt32 = { switch st.kind { case .approval: return 0xF5B301; case .done: return 0x30D158; case .working: return accent; case .thinking: return 0x64D2FF; default: return 0x8E8E93 } }()
        let ps = NSMutableParagraphStyle(); ps.lineBreakMode = .byTruncatingTail
        let nf: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 11.5, weight: .bold), .foregroundColor: NSColor.white]
        var sf: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 8.5), .foregroundColor: NSColor(white: 0.82, alpha: 1)]
        txt(name, NSFont.systemFont(ofSize: 11.5, weight: .bold), .white, NSRect(x: 36, y: 15, width: r.width - 100, height: 14))
        color(dot).setFill(); NSBezierPath(ovalIn: NSRect(x: 36, y: 9, width: 5, height: 5)).fill()
        let ttl = st.kind == .approval ? "Approval" : st.title
        var l2 = st.proj.isEmpty ? "\(ttl) • \(st.sub)" : "\(ttl) • \(st.proj)"
        if (l2 as NSString).size(withAttributes: sf).width > r.width - 126, !st.proj.isEmpty { l2 = st.proj }
        sf[.paragraphStyle] = ps
        txt(l2, NSFont.systemFont(ofSize: 8.5), NSColor(white: 0.82, alpha: 1), NSRect(x: 44, y: 5, width: r.width - 124, height: 12))
        let tr = NSRect(x: 36, y: 2, width: r.width - 116, height: 3.5)
        color(0xFFFFFF, 0.16).setFill(); NSBezierPath(roundedRect: tr, xRadius: 1.75, yRadius: 1.75).fill()
        // timer + percent (right)
        let tm: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold), .foregroundColor: NSColor.white]
        let pc: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular), .foregroundColor: NSColor(white: 0.78, alpha: 1)]
        txt(st.time.isEmpty ? "--:--" : st.time, NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .semibold), .white, NSRect(x: r.maxX - 62, y: 14, width: 55, height: 14), .right)
        txt(us?.s.map { "\($0)%" } ?? "N/A", NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .regular), NSColor(white: 0.78, alpha: 1), NSRect(x: r.maxX - 62, y: 3, width: 55, height: 12), .right)
    }
}

// ---------- expanded detail view for one agent ----------
func elapsedText(_ agent: String, _ st: AgentState) -> String {
    let now = Int(Date().timeIntervalSince1970)
    if let s = Int((readFile("\(AN)/\(agent).start") ?? "").split(separator: " ").first ?? ""), st.kind != .done, st.kind != .idle, st.kind != .dozing, st.kind != .offline { return mmss(now - s) }
    if !st.time.isEmpty { return st.time }
    if let d = readFile("\(AN)/\(agent).done"), let n = Int(d.split(separator: " ").last ?? "") { return mmss(n) }
    return "--:--"
}
final class InfoView: NSView {
    let agent: String, name: String, accent: UInt32
    var st: AgentState
    lazy var appImg: NSImage? = appIcon(agent == "claude" ? "Claude" : "ChatGPT")
    init(agent: String, name: String, accent: UInt32) {
        self.agent = agent; self.name = name; self.accent = accent; st = agentState(agent)
        super.init(frame: NSRect(x: 0, y: 0, width: 214, height: 30)); wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: 214, height: 30) }
    lazy var vibey = Vibey(agent: agent, accent: accent)
    func refresh() { st = agentState(agent); needsDisplay = true; vibey.show(st, in: self, x: 30) }
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); if window != nil { refresh() } }
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds
        NSGraphicsContext.current?.imageInterpolation = .high
        if let i = appImg { i.draw(in: NSRect(x: 2, y: 3, width: 24, height: 24)) }
        NSColor(white: 1, alpha: 0.3).setFill(); NSRect(x: 64, y: 4, width: 1, height: 22).fill()
        let ps = NSMutableParagraphStyle(); ps.lineBreakMode = .byTruncatingTail
        let t: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 12.5, weight: .bold), .foregroundColor: NSColor.white]
        let s: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor(white: 0.85, alpha: 1), .paragraphStyle: ps]
        let x0: CGFloat = 74
        if st.kind == .approval {
            let pill = NSRect(x: x0, y: 14, width: 96, height: 14)
            color(0xF5B301, 0.28).setFill(); NSBezierPath(roundedRect: pill, xRadius: 7, yRadius: 7).fill()
            if let w = symc("exclamationmark.triangle.fill", color(0xF5B301)) { w.draw(in: NSRect(x: pill.minX + 5, y: 15.5, width: 11, height: 11)) }
            txt("Needs approval", NSFont.systemFont(ofSize: 10, weight: .semibold), color(0xFFD60A), NSRect(x: pill.minX + 19, y: pill.minY, width: 78, height: 14))
            txt(st.proj.isEmpty ? "waiting for you" : st.proj, NSFont.systemFont(ofSize: 10), NSColor(white: 0.85, alpha: 1), NSRect(x: x0, y: 2, width: r.width - x0 - 4, height: 12))
        } else {
            txt(name, NSFont.systemFont(ofSize: 12.5, weight: .bold), .white, NSRect(x: x0, y: 14, width: r.width - x0 - 4, height: 14))
            let l2 = st.proj.isEmpty ? st.title : "\(st.proj) – \(st.title)"
            txt(l2, NSFont.systemFont(ofSize: 10), NSColor(white: 0.85, alpha: 1), NSRect(x: x0, y: 2, width: r.width - x0 - 4, height: 12))
        }
    }
}
final class TimerChip: NSView {
    let agent: String, label: String
    init(agent: String, label: String) { self.agent = agent; self.label = label; super.init(frame: NSRect(x: 0, y: 0, width: 70, height: 30)) }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: 70, height: 30) }
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds
        color(0x1C1C1E).setFill(); NSBezierPath(roundedRect: r.insetBy(dx: 0.75, dy: 0.75), xRadius: 8, yRadius: 8).fill()
        let a1: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 8.5), .foregroundColor: NSColor(white: 0.7, alpha: 1)]
        let a2: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.white]
        txt(label, NSFont.systemFont(ofSize: 8.5), NSColor(white: 0.7, alpha: 1), NSRect(x: 0, y: 17, width: r.width, height: 11), .center)
        let t = NSAttributedString(string: elapsedText(agent, agentState(agent)), attributes: a2)
        let w = t.size().width + 16
        if let c = sym("clock") { c.draw(in: NSRect(x: r.midX - w / 2, y: 4, width: 12, height: 12)) }
        txt(elapsedText(agent, agentState(agent)), NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .semibold), .white, NSRect(x: r.midX - w / 2 + 16, y: 3, width: w, height: 15))
    }
}
final class UsageChip: NSView {
    let agent: String, weekly: Bool
    var wd: CGFloat { weekly ? 124 : 100 }
    init(agent: String, weekly: Bool) { self.agent = agent; self.weekly = weekly; super.init(frame: NSRect(x: 0, y: 0, width: weekly ? 124 : 100, height: 30)) }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: wd, height: 30) }
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds
        color(0x1C1C1E).setFill(); NSBezierPath(roundedRect: r.insetBy(dx: 0.75, dy: 0.75), xRadius: 8, yRadius: 8).fill()
        let u = usage(agent), v = weekly ? u?.w : u?.s, rs = weekly ? (u?.wr ?? 0) : (u?.sr ?? 0)
        let a1: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 8.5), .foregroundColor: NSColor(white: 0.7, alpha: 1)]
        let a2: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.white]
        txt(weekly ? "Weekly" : "Session", NSFont.systemFont(ofSize: 8.5), NSColor(white: 0.7, alpha: 1), NSRect(x: 9, y: 17, width: 50, height: 11))
        txt(v.map { "\($0)%" } ?? "N/A", NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold), v == nil ? .white : color(weekly ? 0x0A84FF : (agent == "claude" ? 0x30D158 : 0xA78BFA)), NSRect(x: 9, y: 2, width: 44, height: 15))
        let rt = resetText(rs)
        if !rt.isEmpty { txt("Resets in " + rt, NSFont.systemFont(ofSize: 8.5), NSColor(white: 0.7, alpha: 1), NSRect(x: 50, y: 17, width: r.width - 59, height: 11), .right) }
        let tr = NSRect(x: 52, y: 6, width: r.width - 62, height: 5)
        color(0xFFFFFF, 0.16).setFill(); NSBezierPath(roundedRect: tr, xRadius: 2.5, yRadius: 2.5).fill()
        if let v = v {
            color(weekly ? 0x0A84FF : (agent == "claude" ? 0x30D158 : 0xA78BFA)).setFill()
            NSBezierPath(roundedRect: NSRect(x: tr.minX, y: tr.minY, width: max(5, tr.width * CGFloat(v) / 100), height: 5), xRadius: 2.5, yRadius: 2.5).fill()
        }
    }
}

// ---------- action buttons ----------
final class Action: NSObject {
    let fn: () -> Void; var last = Date.distantPast
    init(_ f: @escaping () -> Void) { fn = f }
    @objc func run() { guard Date().timeIntervalSince(last) > 0.4 else { return }; last = Date(); log("tap"); fn() }
}
// Buttons are drawn by us and use the same touch handling as the Claude/Codex cards (NSButton clicks never arrived in a system-wide bar).
final class TapButton: NSView {
    var title: String { didSet { invalidateIntrinsicContentSize(); needsDisplay = true } }
    let image: NSImage?, fixedWidth: CGFloat, action: Action
    var pressed = false { didSet { needsDisplay = true } }
    var pulse = false
    var extra: CGFloat = 0 { didSet { invalidateIntrinsicContentSize() } }
    var bg: UInt32 = 0x1C1C1E, ring: UInt32? = nil, dot: UInt32? = nil
    init(title: String, image: NSImage?, width: CGFloat, action: Action) {
        self.title = title; self.image = image; self.fixedWidth = width; self.action = action
        super.init(frame: NSRect(x: 0, y: 0, width: max(width, 44), height: 30)); wantsLayer = true
        let g = NSClickGestureRecognizer(target: action, action: #selector(Action.run))
        g.allowedTouchTypes = .direct; addGestureRecognizer(g); allowedTouchTypes = .direct
    }
    required init?(coder: NSCoder) { fatalError() }
    var label: String { (image != nil && fixedWidth > 0) ? "" : title }
    static let font = NSFont.systemFont(ofSize: 11, weight: .medium)
    override var intrinsicContentSize: NSSize {
        if fixedWidth > 0 { return NSSize(width: fixedWidth + extra, height: 30) }
        let tw = label.isEmpty ? 0 : min(120, (label as NSString).size(withAttributes: [.font: TapButton.font]).width)
        return NSSize(width: 20 + (image != nil ? 32 : 0) + tw + (dot != nil ? 14 : 0) + extra, height: 30)
    }
    override func touchesBegan(with event: NSEvent) { lastTouchAt = animClock(); pressed = true }
    override func touchesEnded(with event: NSEvent) { pressed = false; action.run() }
    override func touchesCancelled(with event: NSEvent) { pressed = false }
    override func draw(_ dirtyRect: NSRect) {
        let r = bounds
        NSGraphicsContext.saveGraphicsState(); defer { NSGraphicsContext.restoreGraphicsState() }
        if pressed { let tf = NSAffineTransform(); tf.translateX(by: r.midX, yBy: r.midY); tf.scale(by: 0.9); tf.translateX(by: -r.midX, yBy: -r.midY); tf.concat() }
        let rr = NSBezierPath(roundedRect: r.insetBy(dx: 0.75, dy: 0.75), xRadius: 8, yRadius: 8)
        color(pressed ? 0x3A3A3C : bg).setFill(); rr.fill()
        if let c = ring { color(c).setStroke(); rr.lineWidth = 1.5; rr.stroke() }
        if pulse { color(0xF5B301, CGFloat(0.4 + 0.6 * (0.5 + 0.5 * sin(animClock() * 6)))).setStroke(); rr.lineWidth = 2; rr.stroke(); animate(self, 0.12) }
        let attrs: [NSAttributedString.Key: Any] = [.font: TapButton.font, .foregroundColor: NSColor.white]
        let t = label, tw = t.isEmpty ? 0 : min(120, (t as NSString).size(withAttributes: attrs).width)
        let iw: CGFloat = image != nil ? 28 : 0, gap: CGFloat = (iw > 0 && tw > 0) ? 5 : 0
        let dw: CGFloat = dot != nil ? 14 : 0
        var x = (r.width - (iw + gap + tw + dw)) / 2
        if let img = image {
            NSGraphicsContext.current?.imageInterpolation = .high
            img.draw(in: iconRect(img, in: NSRect(x: x, y: (r.height - iw) / 2, width: iw, height: iw))); x += iw + gap
        }
        if !t.isEmpty { txt(t, TapButton.font, .white, NSRect(x: x, y: 0, width: tw + 2, height: r.height)) }
        if let d = dot { color(d).setFill(); NSBezierPath(ovalIn: NSRect(x: x + tw + 6, y: (r.height - 6) / 2, width: 6, height: 6)).fill() }
    }
}
func button(_ title: String, _ img: NSImage?, width: CGFloat = 0, _ fn: @escaping () -> Void) -> TapButton {
    let a = Action(fn)
    return TapButton(title: title, image: img, width: width, action: a)
}
func symc(_ n: String, _ c: NSColor) -> NSImage? { NSImage(systemSymbolName: n, accessibilityDescription: nil)?.withSymbolConfiguration(NSImage.SymbolConfiguration(paletteColors: [c])).map(tagSym) }
final class Gap: NSView {   // empty space between two blocks
    let w: CGFloat
    init(_ w: CGFloat) { self.w = w; super.init(frame: NSRect(x: 0, y: 0, width: w, height: 30)) }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: w, height: 30) }
}
final class Sep: NSView {
    override var intrinsicContentSize: NSSize { NSSize(width: 4, height: 30) }
    override func draw(_ r: NSRect) { NSColor(white: 1, alpha: 0.35).setFill(); NSRect(x: 1.5, y: 4, width: 1, height: 22).fill() }
}
// Live system numbers (only polled while visible)
final class StatChip: NSView {
    let label: String, symbolName: String, cmd: String, w: CGFloat, warnAt: Int
    var value = "--", timer: Timer?
    init(label: String, symbol: String, cmd: String, width: CGFloat, warnAt: Int = 90) {
        self.label = label; symbolName = symbol; self.cmd = cmd; w = width; self.warnAt = warnAt
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 30))
    }
    required init?(coder: NSCoder) { fatalError() }
    override var intrinsicContentSize: NSSize { NSSize(width: w, height: 30) }
    func start() {
        if timer != nil { return }
        poll(); timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in self?.poll() }
    }
    func poll() {
        DispatchQueue.global().async { [weak self] in
            guard let s = self else { return }
            let v = shOut(s.cmd); DispatchQueue.main.async { s.value = v.isEmpty ? "--" : v; s.needsDisplay = true }
        }
    }
    override func viewDidMoveToWindow() { if window != nil { start() } }
    override func draw(_ dirtyRect: NSRect) {
        start()
        let r = bounds; color(0x1C1C1E).setFill(); NSBezierPath(roundedRect: r.insetBy(dx: 0.75, dy: 0.75), xRadius: 8, yRadius: 8).fill()
        let n = Int(value) ?? 0, bad = value != "--" && value != "on" && value != "off" && warnAt > 0 && n >= warnAt
        let col: NSColor = value == "off" ? NSColor.systemGray : (bad ? NSColor.systemRed : (label.isEmpty ? NSColor.systemBlue : NSColor.systemGreen))
        if label.isEmpty {
            if let i = symc(symbolName, col) { i.draw(in: NSRect(x: (r.width - 18) / 2, y: 6, width: 18, height: 18)) }
            return
        }
        if let i = symc(symbolName, NSColor(white: 0.9, alpha: 1)) { i.draw(in: NSRect(x: 8, y: 8, width: 14, height: 14)) }
        let a: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 10, weight: .regular), .foregroundColor: NSColor(white: 0.85, alpha: 1)]
        let b: [NSAttributedString.Key: Any] = [.font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .semibold), .foregroundColor: col]
        (label as NSString).draw(at: NSPoint(x: 25, y: 15), withAttributes: a)
        ((value == "--" ? "--" : value + "%") as NSString).draw(at: NSPoint(x: 25, y: 3), withAttributes: b)
    }
}
func tagSym(_ i: NSImage) -> NSImage { i.accessibilityDescription = "sym"; return i }
// One icon size rule for the whole bar: symbols at a fixed scale (so strokes match), app/site icons in a 27pt box.
func iconRect(_ img: NSImage, in box: NSRect) -> NSRect {
    var w = img.size.width, h = img.size.height
    if img.accessibilityDescription == "sym" { w *= 1.45; h *= 1.45; let m = max(w, h); if m > 28 { w *= 28 / m; h *= 28 / m } }
    else { let k = 27 / max(w, h, 1); w *= k; h *= k }
    return NSRect(x: box.midX - w / 2, y: box.midY - h / 2, width: w, height: h)
}
func sym(_ n: String) -> NSImage? { NSImage(systemSymbolName: n, accessibilityDescription: nil)?.withSymbolConfiguration(NSImage.SymbolConfiguration(paletteColors: [.white])).map(tagSym) }
func appPath(_ name: String) -> String? {
    for d in ["/Applications", "/System/Applications", "/System/Applications/Utilities", "/System/Library/CoreServices", home + "/Applications", "/Applications/Xcode.app/Contents/Developer/Applications"] {
        let p = "\(d)/\(name).app"; if FileManager.default.fileExists(atPath: p) { return p }
    }
    return nil
}
func rounded(_ i: NSImage, _ s: CGFloat = 96) -> NSImage {
    let n = NSImage(size: NSSize(width: s, height: s)); n.lockFocus()
    NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: s, height: s), xRadius: s * 0.23, yRadius: s * 0.23).addClip()
    NSGraphicsContext.current?.imageInterpolation = .high
    i.draw(in: NSRect(x: 0, y: 0, width: s, height: s), from: .zero, operation: .sourceOver, fraction: 1)
    n.unlockFocus(); return n
}
func appIcon(_ name: String) -> NSImage? { appPath(name).map { rounded(NSWorkspace.shared.icon(forFile: $0)) } }

// Claude usage is written to usage.claude by ~/.devbar/claude-status.sh (Claude Code status line).
let iconDir = DB + "/icons2"
let webApps: [(String, String)] = [("YouTube", "https://www.youtube.com"), ("TikTok", "https://www.tiktok.com"), ("Facebook", "https://www.facebook.com"), ("Instagram", "https://www.instagram.com"), ("X", "https://x.com"), ("Cloudflare", "https://dash.cloudflare.com"), ("Supabase", "https://supabase.com/dashboard")]
func faviconPath(_ url: String) -> String { "\(iconDir)/\((URL(string: url)?.host ?? slug(url)).replacingOccurrences(of: "www.", with: "")).png" }
func whiteSilhouette(_ i: NSImage) -> NSImage {
    let n = NSImage(size: i.size); n.lockFocus(); i.draw(in: NSRect(origin: .zero, size: i.size))
    NSColor.white.set(); NSRect(origin: .zero, size: i.size).fill(using: .sourceAtop); n.unlockFocus(); return n
}
func siteIcon(_ url: String) -> NSImage? {
    guard let i = NSImage(contentsOfFile: faviconPath(url)) else { return nil }
    let h = URL(string: url)?.host ?? ""
    return (h.contains("github.com") || h.contains("vercel.com")) ? whiteSilhouette(i) : rounded(i)
}
func fetchFavicons(_ done: @escaping () -> Void) {
    DispatchQueue.global().async {
        try? FileManager.default.createDirectory(atPath: iconDir, withIntermediateDirectories: true)
        var got = false
        for (_, url) in webApps {
            let f = ["", url]
            guard let h = URL(string: url)?.host else { continue }
            let p = faviconPath(f[1]); if FileManager.default.fileExists(atPath: p) { continue }
            guard let u = URL(string: "https://www.google.com/s2/favicons?domain=\(h)&sz=128"), let d = try? Data(contentsOf: u), d.count > 150, NSImage(data: d) != nil else { log("favicon failed: \(h)"); continue }
            try? d.write(to: URL(fileURLWithPath: p)); got = true
        }
        if got { DispatchQueue.main.async { done() } }
    }
}
func folderSym(_ n: String) -> NSImage? {
    switch n.lowercased() {
    case "home": return symc("house", .white)
    case "desktop": return symc("desktopcomputer", .systemBlue)
    case "downloads": return symc("arrow.down.to.line", .systemBlue)
    case "documents": return symc("doc", .white)
    case "development": return symc("chevron.left.forwardslash.chevron.right", .systemBlue)
    case "pictures": return symc("photo", .systemBlue)
    default: return nil }
}
// ---------- the bar ----------
// The layout saved by the VibeyBar editor (~/.devbar/layout.json). Missing or broken file = the built-in layout.
struct SavedLayout {
    var items: [String] = [], opts: [String: [String: String]] = [:], pos: [String: Double] = [:]   // pos = points from the left end
    static func load() -> SavedLayout? {
        guard let d = FileManager.default.contents(atPath: DB + "/layout.json"),
              let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any],
              let it = j["items"] as? [String], !it.isEmpty else { return nil }
        return SavedLayout(items: it, opts: j["opts"] as? [String: [String: String]] ?? [:], pos: j["pos"] as? [String: Double] ?? [:])
    }
    func hex(_ id: String) -> UInt32? { opts[id]?["color"].flatMap { UInt32($0.replacingOccurrences(of: "#", with: ""), radix: 16) } }
    func scale(_ id: String) -> CGFloat { switch opts[id]?["size"] ?? "" { case "Small": return 0.85; case "Large": return 1.25; default: return 1 } }
}
var barRoom: CGFloat = { let r = UserDefaults.standard.double(forKey: "barRoom"); return r >= 900 && r <= 1000 ? CGFloat(r) : 1000 }(), lastFit = "", fitDone = false
final class Bar: NSObject, NSTouchBarDelegate {
    weak var clock: NSView?
    var bar = NSTouchBar(), infos: [InfoView] = [], chips: [NSView] = [], menuChips: [NSView] = [], menus: [NSTouchBar] = [], cards: [CardView] = [], items: [NSTouchBarItem.Identifier: NSTouchBarItem] = [:]
    func id(_ s: String) -> NSTouchBarItem.Identifier { NSTouchBarItem.Identifier("com.devbar.\(s)") }
    func custom(_ s: String, _ v: NSView) -> NSTouchBarItem { let i = NSCustomTouchBarItem(identifier: id(s)); i.view = v; return i }
    func sep(_ s: String) -> NSTouchBarItem { custom(s, Sep()) }
    // A menu is a second system Touch Bar that replaces the main one (a popover item closes itself in system-modal bars).
    // layout: [<] [highlighted title pill] content...
    // Spread the free width over the buttons so a tab fills the whole bar (no big gaps).
    func stretch(_ list: [NSTouchBarItem]) {
        let views = list.compactMap { ($0 as? NSCustomTouchBarItem)?.view }
        let total = views.reduce(CGFloat(0)) { $0 + $1.intrinsicContentSize.width } + 8 * CGFloat(max(0, views.count - 1))
        let btns = views.compactMap { $0 as? TapButton }.filter { $0.fixedWidth == 0 }
        if total < 940, !btns.isEmpty { let ex = min(60, (940 - total) / CGFloat(btns.count)); btns.forEach { $0.extra = ex } }
    }
    var tabs: [NSTouchBar] = []
    func it(_ label: String, _ img: NSImage?, _ fn: @escaping () -> Void) -> SIt { SIt(w: 0, label: label, subs: [(img, fn)]) }
    func pillIt(_ label: String, _ symbol: String, _ tint: UInt32) -> SIt {
        SIt(w: 0, label: label, bg: 0x2C2C2E, bold: true, subs: [(symc(symbol, color(tint)), { [unowned self] in presentSystemModal(self.bar) })])
    }
    func go(_ i: Int, _ d: Int) { guard !tabs.isEmpty else { return }; presentSystemModal(tabs[(i + d + tabs.count) % tabs.count]) }
    // A tab = [X] + one strip sized to fill the bar exactly. Too many items? They flow onto more pages; the arrows step through pages, then tabs.
    func tab(_ s: String, head: [SIt], body: [SIt], foot: [SIt], nav: Bool) -> NSTouchBar {
        let budget: CGFloat = 880
        let pages: [[SIt]] = [body]   // one page; a long row scrolls sideways
        var first: NSTouchBar? = nil
        for (k, chunk) in pages.enumerated() {
            var all = head + [SIt(w: 4, sep: true)] + chunk + foot; let idx = tabs.count
            if nav {
                all.append(SIt(w: 40, subs: [(sym("chevron.left"), { [unowned self] in self.go(idx, -1) })]))
                all.append(SIt(w: 40, subs: [(sym("chevron.right"), { [unowned self] in self.go(idx, 1) })]))
            }
            let list: [NSTouchBarItem] = [xBtn("\(s)\(k)"), custom("\(s)\(k).strip", Strip(all, budget: budget))]
            for i in list { items[i.identifier] = i }
            let t = NSTouchBar(); t.delegate = self; t.defaultItemIdentifiers = list.map { $0.identifier }
            menus.append(t); if nav { tabs.append(t) }; if first == nil { first = t }
        }
        return first!
    }
    func xBtn(_ s: String) -> NSTouchBarItem { tbButton("\(s).x", button("", sym("xmark"), width: 40) { presentSystemModal(self.bar) }) }
    func menu(_ s: String, pill: String, symbol: String, tint: UInt32, _ content: [NSTouchBarItem]) -> NSTouchBar {
        let back = xBtn(s)
        let p = button(pill, symc(symbol, color(tint))) { presentSystemModal(self.bar) }
        p.bg = 0x2C2C2E
        let list = [back, tbButton("\(s).pill", p)] + content
        for i in list { items[i.identifier] = i }
        let t = NSTouchBar(); t.delegate = self
        stretch(list)
        t.defaultItemIdentifiers = list.map { $0.identifier }
        menus.append(t); return t
    }
    func opener(_ s: String, label: String?, image: NSImage?, width: CGFloat, _ t: NSTouchBar) -> NSTouchBarItem {
        tbButton(s, button(label ?? "", image, width: width) { presentSystemModal(t) })
    }
    func detail(_ a: String, _ name: String, _ accent: UInt32) {
        let info = InfoView(agent: a, name: name, accent: accent); infos = [info]
        let tm = TimerChip(agent: a, label: a == "claude" ? "Claude" : "ChatGPT")
        let c1 = UsageChip(agent: a, weekly: false), c2 = UsageChip(agent: a, weekly: true); menuChips = [tm, c1, c2]
        let openCmd = a == "codex" ? "open -a ChatGPT 2>/dev/null || open -a Codex" : "\(DB)/devbar ai \(a)"
        let primary: NSTouchBarItem = agentState(a).kind == .approval
            ? tbButton("d\(a).rev", { let b = button("Review", symc("checkmark.circle", .systemGreen)) { sh(openCmd) }; b.pulse = true; return b }())
            : tbButton("d\(a).open", button("Open Session", symc("arrow.up.right.square", .white)) { sh(openCmd) })
        let list: [NSTouchBarItem] = [xBtn("d\(a)"), custom("d\(a).info", info), custom("d\(a).tm", tm), custom("d\(a).c1", c1), custom("d\(a).c2", c2), sep("d\(a).sp"), primary,
            tbButton("d\(a).logs", button("Logs", symc("doc.text", .white)) { sh("open -a TextEdit '\(AN)/log.csv'") }),
            tbButton("d\(a).set", button("Settings", symc("gearshape", .white)) { sh("open '\(DB)'") })]
        for i in list { items[i.identifier] = i }
        let t = NSTouchBar(); t.delegate = self
        stretch(list)
        t.defaultItemIdentifiers = list.map { $0.identifier }
        presentSystemModal(t)
    }
    func tbButton(_ s: String, _ b: NSView) -> NSTouchBarItem { custom(s, b) }
    // Tap a project -> [X] [name] [In Finder] [In Claude] [In ChatGPT] [Terminal] [GitHub] [Xcode] [Set Active]
    func projectMenu(_ nm: String, _ path: String) {
        let hasX = ((try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []).contains { $0.hasSuffix(".xcodeproj") || $0.hasSuffix(".xcworkspace") }
        func po(_ w: String) -> () -> Void { { devbar("proj-open", nm, w) } }
        var its: [SIt] = [
            SIt(w: 0, label: nm, bg: 0x2A1A4A, ring: 0xA855F7, bold: true, subs: [(symc("folder.fill", .white), { presentSystemModal(self.bar) })]),
            SIt(w: 4, sep: true),
            it("In Finder", appIcon("Finder") ?? symc("folder.fill", .systemBlue), po("finder")),
            it("In Claude", appIcon("Claude") ?? symc("sparkles", .systemOrange), po("claude")),
            it("In ChatGPT", appIcon("ChatGPT") ?? symc("bubble.left.fill", .systemPurple), { sh("open -a ChatGPT 2>/dev/null || open -a Codex") }),
            it("Terminal", appIcon("Terminal"), po("term")),
            it("GitHub", sym("link"), po("github"))]
        if hasX { its.append(it("Xcode", appIcon("Xcode") ?? symc("hammer.fill", .systemBlue), po("xcode"))) }
        its.append(it("Set Active", symc("checkmark.circle", .systemGreen)) { devbar("use", nm) })
        let list: [NSTouchBarItem] = [xBtn("pm"), custom("pm.strip", Strip(its, budget: 880))]
        for i in list { items[i.identifier] = i }
        let t = NSTouchBar(); t.delegate = self; t.defaultItemIdentifiers = list.map { $0.identifier }
        presentSystemModal(t)
    }

    // macOS quietly drops items that do not fit. If that happens, pull the layout in a little until everything shows.
    func checkFit(_ b: NSTouchBar, _ out: [NSTouchBarItem]) {
        guard currentBar === b, !screenAsleep else { return }
        let views = out.compactMap { ($0 as? NSCustomTouchBarItem)?.view }, hidden = views.filter { $0.window == nil }.count
        guard hidden < views.count else { return }
        let line = "fit: room \(Int(barRoom)), hidden \(hidden) of \(views.count), x " + views.map { $0.window == nil ? "-" : "\(Int($0.convert($0.bounds, to: nil).minX))" }.joined(separator: " ")
        if line != lastFit { lastFit = line; log(line) }
        if hidden == 0 || fitDone { return }
        if barRoom > 900 { barRoom -= 10 } else { barRoom = 1000; fitDone = true }
        UserDefaults.standard.set(Double(barRoom), forKey: "barRoom")
        presentSystemModal(build())
    }
    func build() -> NSTouchBar {
        items = [:]; cards = []; menus = []; infos = []; chips = []; tabs = []
        let claude = CardView(agent: "claude", name: "Claude", base: 0x4A2616, accent: 0xE8845C)
        let codex = CardView(agent: "codex", name: "ChatGPT", base: 0x2C1F4F, accent: 0xA78BFA)
        cards = [claude, codex]
        claude.onTap = { sh("\(DB)/devbar ai claude") }
        codex.onTap = { sh("open -a ChatGPT 2>/dev/null || open -a Codex") }
        claude.onHold = { [unowned self] in self.detail("claude", "Claude Code", 0xE8845C) }   // hold = menu
        codex.onHold = { [unowned self] in self.detail("codex", "ChatGPT", 0xA78BFA) }
        var order: [NSTouchBarItem] = [custom("claude", claude), sep("sepA"), custom("codex", codex), sep("sepB")]
        var ga: [(img: NSImage?, fn: () -> Void)] = [
            (appIcon("Terminal"), { sh("\(DB)/devbar open term focus") }),
            (appIcon("Safari"), { sh("open -a Safari") })]
        let active = readFile(DB + "/active") ?? ""
        let projs = lines(DB + "/projects.txt").map { $0.split(separator: "|", omittingEmptySubsequences: false).map(String.init) }
        // Bookmarks
        let bm: [SIt] = webApps.map { w in it(w.0, siteIcon(w.1) ?? sym("globe")) { sh("open -a Safari '\(w.1)'") } }
        let bmBar = tab("webapps", head: [pillIt("Web Apps", "globe", 0x4DA3FF)], body: bm, foot: [], nav: false); ga.append((symc("globe", .systemBlue), { presentSystemModal(bmBar) }))
        // Folders
        func fpath(_ n: String) -> String {
            for l in lines(DB + "/folders.txt") { let f = l.split(separator: "|", omittingEmptySubsequences: false).map(String.init); if f.count >= 2, f[0] == n { return f[1].hasPrefix("~") ? home + String(f[1].dropFirst()) : f[1] } }
            return n == "Home" ? home : home + "/" + n
        }
        var fd: [SIt] = []
        for n in ["Home", "Desktop", "Downloads", "Documents", "Development", "Pictures"] {
            let p = fpath(n); guard FileManager.default.fileExists(atPath: p) else { continue }
            fd.append(it(n, NSWorkspace.shared.icon(forFile: p)) { sh("open " + q(p)) })
        }
        let fdBar = tab("folders", head: [pillIt("Folders", "folder.fill", 0x0A84FF)], body: fd, foot: [], nav: false); ga.append((symc("folder.fill", .systemBlue), { presentSystemModal(fdBar) }))
        // Apps
        let ap: [SIt] = ["Finder", "Xcode", "Notes", "Mail", "App Store", "Calculator", "Calendar"].map { n in it(n, appIcon(n) ?? sym("app.fill")) { sh("open -a '\(n)'") } }
        let apBar = tab("apps", head: [pillIt("Apps", "square.grid.2x2.fill", 0x1E90FF)], body: ap, foot: [], nav: false)
        ga.append((symc("square.grid.2x2.fill", .systemBlue), { presentSystemModal(apBar) }))
        var si: [SIt] = ga.map { SIt(w: 32, subs: [$0]) }
        // Projects
        var pr: [SIt] = []
        func projIcon(_ n: String) -> String {
            let l = n.lowercased()
            if l.contains("diagnos") { return "car.fill" }; if l.contains("shift") { return "scooter" }
            if l.contains("ride") { return "gamecontroller.fill" }; if l.contains("studio") { return "paintpalette.fill" }; if l.contains("modz") { return "bag.fill" }; return "folder.fill"
        }
        for p in projs where p.count >= 2 {
            let nm = p[0], path = p[1]
            var dotc: UInt32 = 0x8E8E93
            if path.isEmpty { dotc = 0x8E8E93 } else if !FileManager.default.fileExists(atPath: path) { dotc = 0xFF453A }
            else if let g = gitDots[path] { dotc = g }
            let pcol: NSColor = { let l = nm.lowercased(); return l.contains("shift") ? .systemYellow : l.contains("ride") ? .systemPurple : l.contains("modz") ? .systemCyan : l.contains("studio") ? .systemTeal : .white }()
            var x = it(nm, symc(projIcon(nm), pcol)) { [unowned self] in
                if path.isEmpty || !FileManager.default.fileExists(atPath: path) {   // first tap: ask where the project lives (once)
                    pickFolder("Where is the \(nm) project folder?") { devbar("project", "add", $0, nm) }
                } else { self.projectMenu(nm, path) } }
            x.dot = dotc; if nm == active { x.ring = 0xA855F7; x.bg = 0x2A1A4A }
            pr.append(x)
        }
        pr.append(it("Add", symc("plus", .white)) { pickFolder("Choose a project folder") { devbar("project", "add", $0) } })
        let prBar = tab("projects", head: [pillIt("Projects", "square.stack.3d.up.fill", 0xFFFFFF)], body: pr, foot: [], nav: false)
        si.append(SIt(w: 96, label: "Projects ⌄", subs: [(symc("square.stack.3d.up.fill", .white), { presentSystemModal(prBar) })]))
        // Apple Control Strip, expanded (from the "..." inside Tools)
        let cItems: [NSTouchBarItem] = [xBtn("ctl"),
            custom("cb", IconGroup([(sym("sun.min"), { setBrightness(max(0, getBrightness() - 0.0625)) }), (sym("sun.max"), { setBrightness(min(1, getBrightness() + 0.0625)) })], itemWidth: 56, gap: 6)),
            tbButton("cmc", button("Mission Control", appIcon("Mission Control") ?? symc("rectangle.3.group", .white)) { sh("open -a 'Mission Control'") }),
            tbButton("clp", button("Launchpad", appIcon("Launchpad") ?? symc("square.grid.3x3.fill", .white)) { sh("open -a Launchpad 2>/dev/null || open -a Apps") }),
            sep("cs1"),
            custom("cm", IconGroup([(sym("backward.fill"), { mediaKey(18) }), (sym("playpause.fill"), { mediaKey(16) }), (sym("forward.fill"), { mediaKey(17) })], itemWidth: 62, joined: true)),
            sep("cs2"),
            custom("cv", IconGroup([(sym("speaker.slash.fill"), { sh("osascript -e 'set volume output muted (not (output muted of (get volume settings)))'") }),
                                    (sym("speaker.fill"), { setVolume(max(0, getVolume() - 0.0625), force: true) }),
                                    (sym("speaker.wave.3.fill"), { setVolume(min(1, getVolume() + 0.0625), force: true) })], itemWidth: 56, gap: 6)),
            custom("csiri", IconGroup([(appIcon("Siri") ?? symc("waveform.circle.fill", .systemPurple), { sh("open -a Siri") })], itemWidth: 50))]
        for i in cItems { items[i.identifier] = i }
        let sysBar = NSTouchBar(); sysBar.delegate = self; stretch(cItems); sysBar.defaultItemIdentifiers = cItems.map { $0.identifier }; menus.append(sysBar)
        // Tools
        let tt: [SIt] = [
            it("Screenshot", symc("viewfinder", .white)) { sh("screencapture -ic") },
            it("Record", appIcon("Screenshot") ?? symc("record.circle", .systemRed)) { sh("open -a Screenshot") },
            it("Quick Note", appIcon("Notes") ?? symc("note.text", .systemYellow)) { sh("open -a Notes") },
            it("Sidecar", appIcon("System Settings") ?? symc("ipad.landscape", .white)) { sh("open 'x-apple.systempreferences:com.apple.Displays-Settings.extension'") },
            it("Activity Monitor", appIcon("Activity Monitor") ?? symc("waveform.path.ecg", .systemGreen)) { sh("open -a 'Activity Monitor'") },
            it("Clipboard", symc("doc.on.clipboard", .white)) { sh(#"osascript -e 'display notification (do shell script "pbpaste | head -c 200") with title "Clipboard"'"#) },
            SIt(w: 4, sep: true),
            SIt(w: 46, subs: [(symc("ellipsis", .white), { presentSystemModal(sysBar) })])]
        // brightness / volume: tap = full-width slider
        func sliderBar(_ k: String, low: String, high: String, get: @escaping () -> CGFloat, set: @escaping (CGFloat, Bool) -> Void) -> () -> Void {
            let v = SliderView(low: low, high: high, value: get(), width: 880, onChange: set)
            let list = [xBtn(k), custom("\(k).slider", v)]
            for i in list { items[i.identifier] = i }
            let t = NSTouchBar(); t.delegate = self; t.defaultItemIdentifiers = list.map { $0.identifier }; menus.append(t)
            return { v.value = get(); presentSystemModal(t) }
        }
        let openBright = sliderBar("brightness", low: "sun.min", high: "sun.max", get: { getBrightness() }, set: { v, _ in setBrightness(v) })
        let openVol = sliderBar("volume", low: "speaker.fill", high: "speaker.wave.3.fill", get: { getVolume() }, set: { v, f in setVolume(v, force: f) })
        si.append(SIt(w: 4, sep: true))
        si.append(SIt(w: 32, subs: [(sym("sun.max"), openBright)]))
        si.append(SIt(w: 32, subs: [(sym("speaker.wave.2.fill"), openVol)]))
        si.append(SIt(w: 90, subs: [(sym("backward.fill"), { mediaKey(18) }), (sym("playpause.fill"), { mediaKey(16) }), (sym("forward.fill"), { mediaKey(17) })]))
        si.append(SIt(w: 4, sep: true))
        si.append(SIt(w: 32, subs: [(appIcon("Siri") ?? symc("waveform.circle.fill", .systemPurple), { sh("open -a Siri") })]))
        let tlBar = tab("tools", head: [pillIt("Tools", "wrench.and.screwdriver.fill", 0x0A84FF)], body: tt, foot: [], nav: false)
        si.append(SIt(w: 32, subs: [(symc("ellipsis", .white), { presentSystemModal(tlBar) })]))
        if let lay = SavedLayout.load() {
            var known: [String: SIt] = [:]
            for (i, k) in ["terminal", "safari", "webmenu", "foldermenu", "appsmenu"].enumerated() where i < ga.count { known[k] = SIt(w: 32, subs: [ga[i]]) }
            let openProjects: () -> Void = { presentSystemModal(prBar) }, openTools: () -> Void = { presentSystemModal(tlBar) }
            known["projects"] = SIt(w: 96, label: "Projects ⌄", subs: [(symc("square.stack.3d.up.fill", .white), openProjects)])
            known["tools"] = SIt(w: 32, subs: [(symc("ellipsis", .white), openTools)])
            known["bright"] = SIt(w: 32, subs: [(sym("sun.max"), openBright)])
            known["volume"] = SIt(w: 32, subs: [(sym("speaker.wave.2.fill"), openVol)])
            known["media"] = SIt(w: 90, subs: [(sym("backward.fill"), { mediaKey(18) }), (sym("playpause.fill"), { mediaKey(16) }), (sym("forward.fill"), { mediaKey(17) })])
            known["siri"] = SIt(w: 32, subs: [(appIcon("Siri") ?? symc("waveform.circle.fill", .systemPurple), { sh("open -a Siri") })])
            known["mission"] = it("Mission Control", appIcon("Mission Control") ?? symc("rectangle.3.group", .white)) { sh("open -a 'Mission Control'") }
            func key(_ l: String) -> String { l.lowercased().replacingOccurrences(of: " ", with: "") }
            for x in bm + ap { known[key(x.label)] = SIt(w: 32, subs: x.subs) }   // sites and apps: picture only
            for x in fd { known[key(x.label)] = x }
            for x in pr { known["p:" + x.label] = x }
            for x in tt where !x.label.isEmpty { known[["Screenshot": "shot", "Clipboard": "clipb", "Activity Monitor": "activity"][x.label] ?? key(x.label)] = x }
            var out: [NSTouchBarItem] = [], run: [SIt] = [], n = 0
            cards = []
            // Blocks sit where the editor put them. macOS leaves 8 points between separate items, so empty space is filled with a Gap of the right width.
            var edge: CGFloat = 0, runEnd: CGFloat = 0, gaps = 0
            func want(_ id: String) -> CGFloat? { lay.pos[id].map { CGFloat($0) * barRoom / 1000 } }
            func start() -> CGFloat { out.isEmpty ? 0 : edge + 8 }
            func add(_ i: NSTouchBarItem) {
                let w = (i as? NSCustomTouchBarItem)?.view.intrinsicContentSize.width ?? 0
                edge = start() + w; out.append(i)
            }
            func flush() {
                if run.isEmpty { return }
                n += 1; add(custom("strip\(n)", Strip(run))); run = []
            }
            func space(_ id: String) {
                flush()
                guard let p = want(id) else { return }
                let w = (p - start() - 8).rounded()
                if w >= 2 { gaps += 1; let g = custom("gap\(gaps)", Gap(w)); g.visibilityPriority = .low; add(g) }   // if it is ever too tight, space goes before blocks
            }
            func join(_ id: String, _ it: SIt) {
                var x = it; x.gap = 3
                if run.isEmpty { space(id); runEnd = start() }
                else { let g = max(3, ((want(id) ?? 0) - runEnd).rounded()); run[run.count - 1].gap = g; runEnd += g }
                runEnd += x.w; run.append(x)
            }
            for id in lay.items {
                switch id {
                case "claude", "chatgpt":
                    space(id)
                    let isC = id == "claude", old = isC ? claude : codex
                    let c = CardView(agent: old.agent, name: lay.opts[id]?["label"] ?? old.name, base: lay.hex(id) ?? old.base, accent: old.accent)
                    c.onTap = old.onTap; c.onHold = old.onHold; c.w = max(166, (166 * lay.scale(id)).rounded())
                    if let h = lay.opts[id]?["hold"] { if h == "Nothing" { c.onHold = {} } else if h == "Open the app" { c.onHold = old.onTap } }
                    cards.append(c); add(custom(id, c))
                case "clock": space(id); let k = ClockView(); clock = k; add(custom("clock", k))
                case "sep1", "sep2": space(id); add(sep(id))
                case "sep3", "sep4": join(id, SIt(w: 4, sep: true))
                case "ctimer": space(id); let k = TimerChip(agent: "claude", label: "Claude"); chips.append(k); add(custom(id, k))
                case "cses": space(id); let k = UsageChip(agent: "claude", weekly: false); chips.append(k); add(custom(id, k))
                case "cweek": space(id); let k = UsageChip(agent: "claude", weekly: true); chips.append(k); add(custom(id, k))
                default:
                    guard var x = known[id] else { continue }   // e.g. a project that was removed
                    if let l = lay.opts[id]?["label"] { x.label = l; if l.isEmpty { x.w = 32 } }
                    if let h = lay.hex(id) { x.bg = h }
                    if !x.label.isEmpty { x.w = max(x.w, Strip.natural(x, 10)) }
                    x.w = (x.w * lay.scale(id)).rounded()
                    join(id, x)
                }
            }
            flush()
            for i in out { items[i.identifier] = i }
            let b = NSTouchBar(); b.delegate = self
            b.defaultItemIdentifiers = out.map { $0.identifier }
            bar = b
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.checkFit(b, out) }
            return b
        }
        for i in si.indices { si[i].gap = 3 }
        order.append(custom("strip", Strip(si)))
        let clockV = ClockView(); clock = clockV; order.append(custom("clock", clockV))
        for i in order { items[i.identifier] = i }
        let b = NSTouchBar(); b.delegate = self
        let sv = (order[order.count - 2] as? NSCustomTouchBarItem)?.view ?? NSView()
        let ex = max(0, min(30, (930 - (2 * 166 + 8 + sv.intrinsicContentSize.width + 62 + 5 * 8)) / 2)); claude.w = 166 + ex; codex.w = 166 + ex
        b.defaultItemIdentifiers = order.map { $0.identifier }
        bar = b; return b
    }
    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? { items[identifier] }
}


// ---------- battery + clock (far right) ----------
var battPct = 100, battCharging = false
func refreshBattery() {
    DispatchQueue.global().async {
        let o = shOut("pmset -g batt")
        let p = o.range(of: #"\d+(?=%)"#, options: .regularExpression).flatMap { Int(o[$0]) } ?? 100
        let c = o.contains("AC Power") && !o.contains("discharging")
        DispatchQueue.main.async { battPct = p; battCharging = c; }
    }
}
final class ClockView: NSView {
    override var intrinsicContentSize: NSSize { NSSize(width: 62, height: 30) }
    override func draw(_ d: NSRect) {
        let lvl = CGFloat(max(0, min(100, battPct))) / 100
        let col: NSColor = battCharging ? .systemGreen : (battPct <= 20 ? .systemRed : .white)
        let bx: CGFloat = 1, by: CGFloat = 10
        col.withAlphaComponent(0.9).setStroke()
        let body = NSBezierPath(roundedRect: NSRect(x: bx, y: by, width: 20, height: 10), xRadius: 3, yRadius: 3); body.lineWidth = 1; body.stroke()
        col.withAlphaComponent(0.9).setFill()
        NSRect(x: bx + 20.5, y: by + 3, width: 1.6, height: 4).fill()
        NSBezierPath(roundedRect: NSRect(x: bx + 1.6, y: by + 1.6, width: max(2, 16.8 * lvl), height: 6.8), xRadius: 1.8, yRadius: 1.8).fill()
        if battCharging {
            let b = NSBezierPath(); b.move(to: NSPoint(x: 12, y: 19)); b.line(to: NSPoint(x: 8, y: 14.5)); b.line(to: NSPoint(x: 11, y: 14.5)); b.line(to: NSPoint(x: 9, y: 11)); b.line(to: NSPoint(x: 13.5, y: 15.5)); b.line(to: NSPoint(x: 10.5, y: 15.5)); b.close()
            NSColor.black.setFill(); b.fill()
        }
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        txt(f.string(from: Date()), .systemFont(ofSize: 13, weight: .bold), .white, NSRect(x: 25, y: 14, width: 38, height: 15))
        txt("\(battPct)%", .systemFont(ofSize: 10.5, weight: .semibold), NSColor(white: 0.85, alpha: 1), NSRect(x: 25, y: 2, width: 38, height: 13))
    }
}

// ---------- present as the system-wide Touch Bar (private API, same calls MTMR uses) ----------
var currentBar: NSTouchBar?, lastShow = Date.distantPast, screenAsleep = false, lastCardDraw = -10.0
let dfrLib = dlopen("/System/Library/PrivateFrameworks/DFRFoundation.framework/DFRFoundation", RTLD_NOW)
let trayID = "com.devbar.tray"
var trayItem: NSCustomTouchBarItem?, trayAction: Action?
// A button in Apple's Control Strip that owns our bar. macOS keeps track of a bar with an owner, and if it is ever put away, tapping Vibey brings it back.
func setupTray() {
    let item = NSCustomTouchBarItem(identifier: NSTouchBarItem.Identifier(trayID))
    let act = Action { if let b = currentBar { presentSystemModal(b) } }
    let img = NSImage(contentsOfFile: "\(DB)/sprites/claude/idle0.png") ?? NSImage(size: NSSize(width: 26, height: 26))
    img.size = NSSize(width: 26, height: 26)
    item.view = NSButton(image: img, target: act, action: #selector(Action.run))
    typealias T = @convention(c) (AnyObject, Selector, NSTouchBarItem) -> Void
    func call(_ name: String, _ x: NSTouchBarItem) -> Bool {
        let sel = NSSelectorFromString(name)
        guard let m = class_getClassMethod(NSTouchBarItem.self, sel) else { return false }
        unsafeBitCast(method_getImplementation(m), to: T.self)(NSTouchBarItem.self, sel, x); return true
    }
    if let old = trayItem { _ = call("removeSystemTrayItem:", old) }
    trayItem = item; trayAction = act
    if !call("addSystemTrayItem:", item) { log("no system tray call on this macOS") }
    trayPresence()
}
func trayPresence() {
    guard let h = dfrLib, let f = dlsym(h, "DFRElementSetControlStripPresenceForIdentifier") else { return }
    typealias E = @convention(c) (NSString, Bool) -> Void
    unsafeBitCast(f, to: E.self)(trayID as NSString, true)
}
var slowShow = false
func presentSystemModal(_ bar: NSTouchBar) {
    let t0 = animClock(); defer { let d = animClock() - t0; slowShow = d > 0.25; if slowShow { log(String(format: "slow: showing the bar took %.1fs", d)) } }
    currentBar = bar; lastShow = Date()
    if let h = dfrLib, let s = dlsym(h, "DFRSystemModalShowsCloseBoxWhenFrontMost") {
        typealias F = @convention(c) (Bool) -> Void; unsafeBitCast(s, to: F.self)(false)
    }
    typealias P = @convention(c) (AnyObject, Selector, NSTouchBar, Int64, AnyObject?) -> Void
    for name in ["presentSystemModalTouchBar:placement:systemTrayItemIdentifier:", "presentSystemModalFunctionBar:placement:systemTrayItemIdentifier:"] {
        let sel = NSSelectorFromString(name)
        if let m = class_getClassMethod(NSTouchBar.self, sel) {
            let owner: AnyObject? = trayItem == nil ? nil : (trayID as NSString)
            unsafeBitCast(method_getImplementation(m), to: P.self)(NSTouchBar.self, sel, bar, 1, owner)
            if trayItem != nil { trayPresence() }
            return
        }
    }
    log("this macOS has no system-modal Touch Bar call I know of")
}

// Things that borrow the Touch Bar (Siri, screenshots, full-screen video, the lock screen) hand it back to Apple's bar, not to us. Notice and take it back.
var showWork: [Int: DispatchWorkItem] = [:]
func soon(_ why: String, _ delays: [Double]) {   // a burst of events ends in one re-show, not dozens
    for (i, d) in delays.enumerated() { showWork[i]?.cancel(); let w = DispatchWorkItem { reassert(why) }; showWork[i] = w; DispatchQueue.main.asyncAfter(deadline: .now() + d, execute: w) }
}
func reassert(_ why: String) {
    guard !screenAsleep, animClock() - lastTouchAt > 0.6, let b = currentBar, Date().timeIntervalSince(lastShow) > 0.5 else { return }
    if why != "app switch" { log("re-show: \(why)") }
    presentSystemModal(b)
}
// Four independent hints that our bar is really on the Touch Bar. Which of them macOS reports varies, so each only counts once it has been true.
func barSignals(_ b: NSTouchBar) -> [String: Bool] {
    let views = b.defaultItemIdentifiers.compactMap { b.item(forIdentifier: $0)?.view }
    let wins = views.compactMap { $0.window }
    var r = ["window": !wins.isEmpty, "visible": b.isVisible, "unhidden": wins.contains { $0.occlusionState.contains(.visible) }]
    if views.contains(where: { $0 is CardView }) { r["drawing"] = animClock() - lastCardDraw < 2.2 }
    return r
}
var seen = Set<String>(), seenBar: ObjectIdentifier?, lostSince: Date?, retries = 0, lastSig = "", wasIdle = false, lastBeat = 0.0, stripPid: pid_t = 0, upTick = 0
func idleSeconds() -> Double { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: UInt32.max)!) }
func keepUp() {   // 4 times a second
    let beat = animClock(); if lastBeat > 0, beat - lastBeat > 1.5, !screenAsleep { log(String(format: "slow: paused for %.1fs", beat - lastBeat)) }; lastBeat = beat
    guard !screenAsleep, let b = currentBar else { return }
    let now = Date(); upTick += 1
    if upTick % 4 == 0 {
        let p = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.controlstrip").first?.processIdentifier ?? 0
        if p != stripPid {
            let old = stripPid; stripPid = p
            if old != 0, p != 0 { log("control strip restarted"); setupTray(); presentSystemModal(b); return }
        }
    }
    if idleSeconds() > 50 { wasIdle = true; lostSince = nil; return }          // the Touch Bar is dimming or off
    if wasIdle { wasIdle = false; log("re-show: back from idle"); presentSystemModal(b); return }
    let s = barSignals(b), line = s.keys.sorted().map { "\($0)=\(s[$0] == true ? 1 : 0)" }.joined(separator: " ")
    if line != lastSig { lastSig = line; log("bar \(line)") }
    if seenBar != ObjectIdentifier(b) { seenBar = ObjectIdentifier(b); seen = []; lostSince = nil; retries = 0 }
    for (k, v) in s where v { seen.insert(k) }
    let lost = s.filter { !$0.value && seen.contains($0.key) }.map { $0.key }.sorted(), since = now.timeIntervalSince(lastShow)
    if lost.isEmpty {
        lostSince = nil; if since > 4 { retries = 0 }
        if since > (slowShow ? 15 : 5), animClock() - lastTouchAt > 3 { presentSystemModal(b) }   // safety net, in case macOS says we are showing when we are not
        return
    }
    if lostSince == nil { lostSince = now }
    if now.timeIntervalSince(lostSince ?? now) > 0.3, since > min(10, 0.6 * pow(2, Double(retries))) {
        retries += 1; log("re-show: lost \(lost.joined(separator: ","))"); presentSystemModal(b)
    }
}
var gitDots: [String: UInt32] = [:]
final class AppDelegate: NSObject, NSApplicationDelegate {
    let bar = Bar(); var sig = ""
    func signature() -> String {
        ["folders.txt", "projects.txt", "active", "layout.json"].map { readFile("\(DB)/\($0)") ?? "" }.joined(separator: "#")
    }
    var awake: NSObjectProtocol?
    func rebuild() {
        let paths = lines("\(DB)/projects.txt").compactMap { l -> String? in let f = l.split(separator: "|", omittingEmptySubsequences: false).map(String.init); return f.count >= 2 && !f[1].isEmpty ? f[1] : nil }
        DispatchQueue.global(qos: .utility).async {
            var d: [String: UInt32] = [:]
            for p in paths where !shOut("git -C \(q(p)) rev-parse --git-dir 2>/dev/null").isEmpty { d[p] = shOut("git -C \(q(p)) status --porcelain 2>/dev/null").isEmpty ? 0x30D158 : 0xFFD60A }
            DispatchQueue.main.async { gitDots = d; presentSystemModal(self.bar.build()) }
        }
    }
    func applicationDidFinishLaunching(_ n: Notification) {
        awake = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "Touch Bar")   // no App Nap while idle
        let nc = NSWorkspace.shared.notificationCenter
        func on(_ name: NSNotification.Name, _ fn: @escaping () -> Void) { _ = nc.addObserver(forName: name, object: nil, queue: .main) { _ in fn() } }
        on(NSWorkspace.screensDidSleepNotification) { screenAsleep = true }
        on(NSWorkspace.willSleepNotification) { screenAsleep = true }
        on(NSWorkspace.screensDidWakeNotification) { screenAsleep = false; soon("screen wake", [0.3, 1.8]) }
        on(NSWorkspace.didWakeNotification) { screenAsleep = false; soon("wake", [0.3, 1.8]) }
        on(NSWorkspace.sessionDidBecomeActiveNotification) { screenAsleep = false; soon("session", [0.3, 1.8]) }
        on(NSWorkspace.activeSpaceDidChangeNotification) { soon("space / full screen", [0.3, 1.8]) }
        on(NSWorkspace.didActivateApplicationNotification) { soon("app switch", [0.35]) }
        on(NSWorkspace.didTerminateApplicationNotification) { soon("app switch", [0.35]) }
        on(NSWorkspace.didLaunchApplicationNotification) {
            if NSWorkspace.shared.runningApplications.contains(where: { $0.localizedName == "MTMR" }) { log("MTMR is open and also wants the Touch Bar") }
            soon("app switch", [0.35])
        }
        Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { _ in keepUp() }
        scanChats(); Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in scanChats() }
        Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in refreshBattery() }
        refreshBattery()
        sig = signature(); setupTray(); presentSystemModal(bar.build())
        fetchCodexUsage();
        rebuild(); fetchFavicons { [weak self] in self?.rebuild() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { log("geometry: " + NSApp.windows.map { NSStringFromRect($0.frame) }.joined(separator: " | ")); if let sc = NSScreen.main { log("screen: \(NSStringFromRect(sc.frame))") } }
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { _ in fetchCodexUsage(); }
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in self.bar.clock?.needsDisplay = true }
        Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            if !screenAsleep, !weakLive.isEmpty { tickLive() }   // only the slider and the Review button still need this
        }
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            self.bar.cards.forEach { $0.refresh() }; self.bar.infos.forEach { $0.refresh() }; (self.bar.chips + self.bar.menuChips).forEach { $0.needsDisplay = true }
            let s = self.signature()
            if s != self.sig { self.sig = s; self.rebuild(); fetchFavicons { [weak self] in self?.rebuild() } }
        }
    }
}
func crashLog(_ why: String) {
    let t = why + "\n" + Thread.callStackSymbols.joined(separator: "\n") + "\n"
    if let h = FileHandle(forWritingAtPath: DB + "/crash.log") ?? { FileManager.default.createFile(atPath: DB + "/crash.log", contents: nil); return FileHandle(forWritingAtPath: DB + "/crash.log") }() { h.seekToEndOfFile(); h.write(t.data(using: .utf8)!); h.closeFile() }
}
signal(SIGPIPE, SIG_IGN)   // a helper that exits early must not take the bar down with it
if let n = (try? FileManager.default.attributesOfItem(atPath: DB + "/devbar.log"))?[.size] as? Int, n > 1_000_000 { truncate(DB + "/devbar.log", 0) }
for sg in [SIGSEGV, SIGILL, SIGTRAP, SIGABRT, SIGBUS, SIGFPE] { signal(sg) { n in crashLog("signal \(n)"); exit(1) } }
NSSetUncaughtExceptionHandler { e in crashLog("exception \(e.name.rawValue): \(e.reason ?? "")") }
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let del = AppDelegate(); app.delegate = del
app.run()
