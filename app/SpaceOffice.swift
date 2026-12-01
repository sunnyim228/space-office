// 🛰 Space Office — your AI coding agents as pixel planets in a tiny space-station office (macOS menu bar).
// No AI calls (0 tokens). Reads small local state files written by agent hooks. Everything stays on this Mac.
import Cocoa
import WebKit
import UserNotifications
import ServiceManagement

let FM = FileManager.default
let HOME = FM.homeDirectoryForCurrentUser
let DATA: URL = {
    if let p = ProcessInfo.processInfo.environment["SPACE_OFFICE_HOME"], !p.isEmpty { return URL(fileURLWithPath: p) }
    return HOME.appendingPathComponent(".space-office")
}()
let NAMES = ["claude": "Claude Code", "gemini": "Gemini CLI", "codex": "Codex CLI"]
let DEFAULT_SKIN = ["claude": "sun", "gemini": "neptune", "codex": "mars"]
let SKINS: [(String, String, NSColor)] = [
    ("sun", "☀ 태양이", NSColor(srgbRed: 0.88, green: 0.54, blue: 0.12, alpha: 1)),
    ("earth", "🌍 지구", NSColor(srgbRed: 0.25, green: 0.50, blue: 0.91, alpha: 1)),
    ("jupiter", "🪐 목성", NSColor(srgbRed: 0.88, green: 0.48, blue: 0.25, alpha: 1)),
    ("mercury", "☿ 수성", NSColor(srgbRed: 0.56, green: 0.53, blue: 0.49, alpha: 1)),
    ("venus", "♀ 금성", NSColor(srgbRed: 0.85, green: 0.64, blue: 0.23, alpha: 1)),
    ("mars", "🔴 화성", NSColor(srgbRed: 0.82, green: 0.41, blue: 0.25, alpha: 1)),
    ("saturn", "♄ 토성", NSColor(srgbRed: 0.79, green: 0.64, blue: 0.23, alpha: 1)),
    ("uranus", "♅ 천왕성", NSColor(srgbRed: 0.18, green: 0.66, blue: 0.62, alpha: 1)),
    ("neptune", "🔱 해왕성", NSColor(srgbRed: 0.31, green: 0.48, blue: 0.88, alpha: 1)),
    ("pluto", "🩷 명왕성", NSColor(srgbRed: 0.75, green: 0.54, blue: 0.42, alpha: 1)),
]

struct Agent { var id: String; var state: String; var t: Double; var on: Double; var task: String }
struct Usage { var h5: Double?; var r5: Double?; var wk: Double?; var rw: Double? }

func readJSON(_ url: URL) -> [String: Any]? {
    guard let d = try? Data(contentsOf: url) else { return nil }
    let clean = Data(String(decoding: d, as: UTF8.self).utf8) // tolerate broken UTF-8 from shell cut
    return (try? JSONSerialization.jsonObject(with: clean)) as? [String: Any]
}
func num(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue }

final class App: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    var item: NSStatusItem!
    let pop = NSPopover()
    var web: WKWebView!
    var agents: [Agent] = []
    var usage: [String: Usage] = [:]
    var config: [String: Any] = [:]
    var prev: [String: String] = [:]
    var prevH5: [String: Double] = [:]
    var angles: [String: Double] = [:]
    var anim: Timer?

    func applicationDidFinishLaunching(_ n: Notification) {
        try? FM.createDirectory(at: DATA.appendingPathComponent("agents"), withIntermediateDirectories: true)
        try? FM.createDirectory(at: DATA.appendingPathComponent("usage"), withIntermediateDirectories: true)
        installScripts()
        config = readJSON(DATA.appendingPathComponent("config.json")) ?? [:]
        item = NSStatusBar.system.statusItem(withLength: 30)
        item.button?.target = self
        item.button?.action = #selector(click)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        let cfg = WKWebViewConfiguration()
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 360, height: 318), configuration: cfg)
        if let u = Bundle.main.url(forResource: "office", withExtension: "html") { web.loadFileURL(u, allowingReadAccessTo: u.deletingLastPathComponent()) }
        let vc = NSViewController(); vc.view = web
        pop.contentViewController = vc; pop.contentSize = NSSize(width: 360, height: 318); pop.behavior = .transient
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        tick()
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        anim = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in self?.drawIcon() }
    }

    func installScripts() {
        let bin = DATA.appendingPathComponent("bin")
        try? FM.createDirectory(at: bin, withIntermediateDirectories: true)
        for s in ["hook", "statusline"] {
            guard let src = Bundle.main.url(forResource: s, withExtension: "sh") else { continue }
            let dst = bin.appendingPathComponent("\(s).sh")
            try? FM.removeItem(at: dst); try? FM.copyItem(at: src, to: dst)
            try? FM.setAttributes([.posixPermissions: 0o755], ofItemAtPath: dst.path)
        }
    }

    // MARK: data
    func tick() {
        var list: [Agent] = []
        let files = (try? FM.contentsOfDirectory(at: DATA.appendingPathComponent("agents"), includingPropertiesForKeys: nil)) ?? []
        for f in files where f.pathExtension == "json" {
            guard let j = readJSON(f) else { continue }
            let id = f.deletingPathExtension().lastPathComponent
            list.append(Agent(id: id, state: j["state"] as? String ?? "off", t: num(j["t"]) ?? 0, on: num(j["on"]) ?? 0, task: j["task"] as? String ?? ""))
        }
        let order = ["claude", "gemini", "codex"]
        agents = list.sorted { (order.firstIndex(of: $0.id) ?? 9, $0.id) < (order.firstIndex(of: $1.id) ?? 9, $1.id) }
        usage = [:]
        for a in agents {
            if let j = readJSON(DATA.appendingPathComponent("usage/\(a.id).json")) {
                var u = Usage(h5: num(j["h5"]), r5: num(j["r5"]), wk: num(j["wk"]), rw: num(j["rw"]))
                if let r = u.r5, r < Date().timeIntervalSince1970 { u = Usage(h5: 0, r5: nil, wk: u.wk, rw: u.rw) } // window passed → reset
                usage[a.id] = u
            }
        }
        notifyChanges()
        push()
    }

    func skin(_ id: String) -> String { (config["skins"] as? [String: String])?[id] ?? DEFAULT_SKIN[id] ?? "earth" }
    func color(_ id: String) -> NSColor { SKINS.first { $0.0 == skin(id) }?.2 ?? .systemBlue }
    func name(_ id: String) -> String { NAMES[id] ?? id }

    func push() {
        var arr: [[String: Any]] = []
        for a in agents { arr.append(["id": a.id, "name": name(a.id), "skin": skin(a.id), "state": a.state, "t": a.t, "on": a.on, "task": a.task]) }
        var us: [String: Any] = [:]
        for (k, u) in usage { var d: [String: Any] = [:]; if let v = u.h5 { d["h5"] = v }; if let v = u.r5 { d["r5"] = v }; if let v = u.wk { d["wk"] = v }; if let v = u.rw { d["rw"] = v }; us[k] = d }
        let payload: [String: Any] = ["agents": arr, "usage": us, "now": Date().timeIntervalSince1970]
        guard let d = try? JSONSerialization.data(withJSONObject: payload), let s = String(data: d, encoding: .utf8) else { return }
        web.evaluateJavaScript("window.spaceUpdate&&window.spaceUpdate(\(s))")
        let working = agents.filter { $0.state == "work" }.map { name($0.id) }
        var tip = "🛰 Space Office"
        tip += agents.isEmpty ? "\n연결된 에이전트 없음 (오른쪽 클릭 → 연결)" : working.isEmpty ? "\n일하는 에이전트 없음" : "\n⌨ " + working.joined(separator: ", ")
        if let u = usage["claude"], let h = u.h5 { tip += "\nClaude 5시간 \(Int(h))%" }
        item.button?.toolTip = tip
    }

    func notify(_ title: String, _ body: String) {
        let c = UNMutableNotificationContent(); c.title = title; c.body = body
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }

    func notifyChanges() {
        for a in agents {
            let p = prev[a.id]
            if let p = p, p != a.state {
                if a.state == "done" { notify("✦ \(name(a.id)) 완료!", a.task.isEmpty ? "일이 끝났어요" : a.task) }
                if p == "off" && a.state != "off" { notify("🚪 \(name(a.id)) 출근", "근무 타이머 시작") }
            }
            prev[a.id] = a.state
            if let h = usage[a.id]?.h5 {
                let ph = prevH5[a.id]
                if let ph = ph {
                    if ph < 70 && h >= 70 && h < 90 { notify("🟡 \(name(a.id)) \(Int(h))%", "무거운 일은 조심! 몸이 커지는 중") }
                    if ph < 90 && h >= 90 { notify("🔋 \(name(a.id)) \(Int(h))% · 회복하러 갔어요", "리셋되면 다시 출근해요") }
                    if ph >= 90 && h < 50 { notify("🌅 \(name(a.id)) 회복! 출근!", "사용량이 리셋됐어요") }
                }
                prevH5[a.id] = h
            }
        }
    }

    // MARK: icon — orbit with one small planet per agent; only working planets move
    func drawIcon() {
        let img = NSImage(size: NSSize(width: 30, height: 18), flipped: false) { _ in
            let c = NSPoint(x: 15, y: 9)
            NSColor(srgbRed: 0.72, green: 0.68, blue: 0.86, alpha: 1).setStroke()
            let o = NSBezierPath(ovalIn: NSRect(x: c.x - 12, y: c.y - 5.6, width: 24, height: 11.2)); o.lineWidth = 0.8; o.stroke()
            NSColor(srgbRed: 0.85, green: 0.81, blue: 0.96, alpha: 1).setFill(); NSRect(x: c.x - 2, y: c.y - 2, width: 4, height: 4).fill()
            if self.agents.isEmpty { return true }
            for (i, a) in self.agents.prefix(5).enumerated() {
                let working = a.state == "work"
                var ang = self.angles[a.id] ?? Double(i) * 2.1
                if working { ang += 0.13; self.angles[a.id] = ang }
                let p = NSPoint(x: c.x + CGFloat(cos(ang)) * 12, y: c.y + CGFloat(sin(ang)) * 5.6)
                let h = self.usage[a.id]?.h5 ?? 0
                let r: CGFloat = 2.6 + CGFloat(min(h, 100) / 100) * 1.4
                let alpha: CGFloat = a.state == "off" ? 0.25 : (working || a.state == "done") ? 1 : 0.6
                self.color(a.id).withAlphaComponent(alpha).setFill()
                NSBezierPath(ovalIn: NSRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)).fill()
                if a.state == "done", Int(Date().timeIntervalSince1970 * 4) % 2 == 0 {
                    NSColor.white.setFill(); NSRect(x: p.x + r, y: p.y + r - 1, width: 1, height: 3).fill(); NSRect(x: p.x + r - 1, y: p.y + r, width: 3, height: 1).fill()
                }
            }
            return true
        }
        img.isTemplate = false
        item.button?.image = img
    }

    // MARK: menu
    @objc func click() {
        if NSApp.currentEvent?.type == .rightMouseUp { showMenu(); return }
        if pop.isShown { pop.performClose(nil) } else if let b = item.button { pop.show(relativeTo: b.bounds, of: b, preferredEdge: .minY); NSApp.activate(ignoringOtherApps: true) }
    }
    func showMenu() {
        let m = NSMenu()
        let connected = claudeConnected()
        m.addItem(withTitle: connected ? "✓ Claude Code 연결됨 — 연결 끊기" : "Claude Code 연결…", action: connected ? #selector(disconnectClaude) : #selector(connectClaude), keyEquivalent: "").target = self
        let sk = NSMenuItem(title: "🪐 행성 모습", action: nil, keyEquivalent: ""); let sm = NSMenu()
        for a in agents.isEmpty ? [Agent(id: "claude", state: "off", t: 0, on: 0, task: "")] : agents {
            let ai = NSMenuItem(title: name(a.id), action: nil, keyEquivalent: ""); let am = NSMenu()
            for s in SKINS { let it = NSMenuItem(title: s.1, action: #selector(setSkin(_:)), keyEquivalent: ""); it.target = self; it.representedObject = [a.id, s.0]; it.state = skin(a.id) == s.0 ? .on : .off; am.addItem(it) }
            ai.submenu = am; sm.addItem(ai)
        }
        sk.submenu = sm; m.addItem(sk)
        let li = NSMenuItem(title: "로그인할 때 열기", action: #selector(toggleLogin), keyEquivalent: ""); li.target = self
        if #available(macOS 13.0, *) { li.state = SMAppService.mainApp.status == .enabled ? .on : .off }
        m.addItem(li)
        m.addItem(withTitle: "데이터 폴더 열기", action: #selector(openData), keyEquivalent: "").target = self
        m.addItem(.separator())
        m.addItem(withTitle: "Space Office 끄기", action: #selector(quit), keyEquivalent: "q").target = self
        item.menu = m; item.button?.performClick(nil); item.menu = nil
    }
    @objc func setSkin(_ s: NSMenuItem) {
        guard let v = s.representedObject as? [String] else { return }
        var sk = config["skins"] as? [String: String] ?? [:]; sk[v[0]] = v[1]; config["skins"] = sk
        if let d = try? JSONSerialization.data(withJSONObject: config, options: .prettyPrinted) { try? d.write(to: DATA.appendingPathComponent("config.json")) }
        push()
    }
    @objc func toggleLogin() {
        if #available(macOS 13.0, *) { let s = SMAppService.mainApp; if s.status == .enabled { try? s.unregister() } else { try? s.register() } }
    }
    @objc func openData() { NSWorkspace.shared.open(DATA) }
    @objc func quit() { NSApp.terminate(nil) }

    // MARK: Claude Code connect (hooks + status line), with backup; disconnect removes only our entries
    var claudeSettings: URL { HOME.appendingPathComponent(".claude/settings.json") }
    let EVENTS = [("SessionStart", "start"), ("UserPromptSubmit", "work"), ("Stop", "done"), ("SessionEnd", "off")]
    func claudeConnected() -> Bool { ((try? String(contentsOf: claudeSettings, encoding: .utf8)) ?? "").contains(DATA.appendingPathComponent("bin/hook.sh").path) }
    func loadSettings() -> [String: Any]? {
        guard FM.fileExists(atPath: claudeSettings.path) else { return [:] }
        guard let d = try? Data(contentsOf: claudeSettings), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        return j
    }
    func saveSettings(_ s: [String: Any]) -> Bool {
        if FM.fileExists(atPath: claudeSettings.path) {
            let f = DateFormatter(); f.dateFormat = "yyyyMMdd-HHmmss"
            try? FM.copyItem(at: claudeSettings, to: claudeSettings.deletingLastPathComponent().appendingPathComponent("settings.json.space-office-backup-\(f.string(from: Date()))"))
        }
        try? FM.createDirectory(at: claudeSettings.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let d = try? JSONSerialization.data(withJSONObject: s, options: [.prettyPrinted, .sortedKeys]),
              (try? JSONSerialization.jsonObject(with: d)) != nil, (try? d.write(to: claudeSettings)) != nil else { return false }
        return true
    }
    @objc func connectClaude() {
        let a = NSAlert(); a.messageText = "Claude Code를 연결할까요?"
        a.informativeText = "~/.claude/settings.json에 Space Office 훅(시작·일·완료·종료 신호)을 추가해요. 기존 파일은 먼저 백업하고, 상태 줄이 비어 있으면 사용량 표시용 상태 줄도 넣어요. 훅은 아무것도 출력하지 않고 항상 바로 끝나서 Claude 작업을 막지 않아요."
        a.addButton(withTitle: "연결"); a.addButton(withTitle: "취소")
        NSApp.activate(ignoringOtherApps: true)
        guard a.runModal() == .alertFirstButtonReturn else { return }
        guard var s = loadSettings() else { alert("settings.json을 읽지 못했어요. 파일 형식을 확인해 주세요. (아무것도 바꾸지 않았어요)"); return }
        var hooks = s["hooks"] as? [String: Any] ?? [:]
        let hook = DATA.appendingPathComponent("bin/hook.sh").path
        for (ev, st) in EVENTS {
            var arr = hooks[ev] as? [[String: Any]] ?? []
            arr.append(["hooks": [["type": "command", "command": "'\(hook)' claude \(st)", "timeout": 5]]])
            hooks[ev] = arr
        }
        s["hooks"] = hooks
        var note = ""
        if s["statusLine"] == nil { s["statusLine"] = ["type": "command", "command": "'\(DATA.appendingPathComponent("bin/statusline.sh").path)'"] }
        else { note = "\n이미 쓰는 상태 줄이 있어서 사용량 표시는 넣지 않았어요 (README의 '상태 줄 함께 쓰기' 참고)." }
        if saveSettings(s) { alert("연결했어요! 새로 여는 Claude Code 세션부터 행성이 출근해요." + note) } else { alert("저장에 실패했어요. 백업 파일로 되돌릴 수 있어요.") }
    }
    @objc func disconnectClaude() {
        guard var s = loadSettings() else { return }
        let mark = DATA.appendingPathComponent("bin").path
        if var hooks = s["hooks"] as? [String: Any] {
            for (k, v) in hooks {
                guard let arr = v as? [[String: Any]] else { continue }
                let kept = arr.filter { e in !((e["hooks"] as? [[String: Any]]) ?? []).contains { ($0["command"] as? String ?? "").contains(mark) } }
                if kept.isEmpty { hooks.removeValue(forKey: k) } else { hooks[k] = kept }
            }
            s["hooks"] = hooks.isEmpty ? nil : hooks
        }
        if let sl = s["statusLine"] as? [String: Any], (sl["command"] as? String ?? "").contains(mark) { s.removeValue(forKey: "statusLine") }
        if saveSettings(s) { alert("연결을 끊었어요. Space Office가 넣은 줄만 지웠어요.") }
    }
    func alert(_ t: String) { let a = NSAlert(); a.messageText = "🛰 Space Office"; a.informativeText = t; a.runModal() }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
