// 🛰 Space Office — multi-agent AI command center on your macOS menu bar.
// Zero AI calls (0 tokens). Reads local hooks from Claude Code, Antigravity, Gemini CLI, and Codex CLI.
import Cocoa
import WebKit
import UserNotifications
import ServiceManagement
import Carbon

let FM = FileManager.default
let HOME = FM.homeDirectoryForCurrentUser
let DATA: URL = {
    if let p = ProcessInfo.processInfo.environment["SPACE_OFFICE_HOME"], !p.isEmpty { return URL(fileURLWithPath: p) }
    return HOME.appendingPathComponent(".space-office")
}()
let TOOL_ORDER = ["claude", "agy", "gemini", "codex"]
let NAMES = ["claude": "Claude Code", "agy": "Antigravity", "gemini": "Gemini CLI", "codex": "Codex CLI"]
let SHORT_NAMES = ["claude": "Claude", "agy": "Antigravity", "gemini": "Gemini", "codex": "Codex"]
let DEFAULT_SKIN = ["claude": "sun", "agy": "earth", "gemini": "neptune", "codex": "mars"]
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

struct SessionInfo {
    var id: String
    var tool: String
    var sid: String
    var state: String
    var t: Double
    var on: Double
    var workAt: Double
    var workSec: Double
    var doneCnt: Int
    var toolCnt: Int
    var cwd: String
    var project: String
    var title: String
    var entry: String
    var task: String
    var ask: String
    var lastTool: String
    var branch: String = ""
    var toolLog: [String] = []
}

struct Agent {
    var id: String        // 1 planet per tool ("claude", "agy", "gemini", "codex")
    var tool: String
    var state: String
    var t: Double
    var on: Double
    var workAt: Double
    var workSec: Double
    var doneCnt: Int
    var toolCnt: Int
    var cwd: String
    var project: String
    var title: String
    var entry: String
    var task: String
    var ask: String
    var lastTool: String
    var sessions: [SessionInfo]
}
struct Usage { var h5: Double?; var r5: Double?; var wk: Double?; var rw: Double?; var est: Bool = false; var tokens: Int? = nil; var limitKind: String? = nil }
// Budgets are weighted-token estimates fitted to one official Claude Code reading (Pro: ~17.9M weighted = 68% of 5h, 8% of weekly).
// Treat percentages as rough; windows (5h block start, weekly reset) are real.
let PLAN_BUDGETS: [(String, String, Double, Double)] = [
    ("pro", "Claude Pro (기본)", 26_000_000, 225_000_000),
    ("max5", "Claude Max 5x", 130_000_000, 1_125_000_000),
    ("max20", "Claude Max 20x", 520_000_000, 4_500_000_000),
]

func readJSON(_ url: URL) -> [String: Any]? {
    guard let d = try? Data(contentsOf: url) else { return nil }
    let clean = Data(String(decoding: d, as: UTF8.self).utf8)
    return (try? JSONSerialization.jsonObject(with: clean)) as? [String: Any]
}
func num(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue }
func shortSid(_ raw: String) -> String {
    let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-")
    return String(raw.unicodeScalars.filter { allowed.contains($0) }.prefix(12))
}
func pidAlive(_ pid: Int) -> Bool {
    guard pid > 1 else { return false }
    if kill(pid_t(pid), 0) == 0 { return true }
    return errno == EPERM
}
// Ultra-fast zero-JSON-allocation extractors for huge JSONL logs (~50x faster than JSONSerialization!)
func fastNum(_ line: Substring, key: String) -> Double {
    guard let r = line.range(of: key) else { return 0 }
    var i = r.upperBound
    while i < line.endIndex && (line[i] == " " || line[i] == "\t") { i = line.index(after: i) }
    let start = i
    while i < line.endIndex && (line[i].isNumber || line[i] == ".") { i = line.index(after: i) }
    guard start < i else { return 0 }
    return Double(line[start..<i]) ?? 0
}
func fastStr(_ line: Substring, key: String) -> String? {
    guard let r = line.range(of: key) else { return nil }
    let start = r.upperBound
    guard let end = line[start...].firstIndex(of: "\"") else { return nil }
    return String(line[start..<end])
}
func stateRank(_ s: String) -> Int {
    switch s {
    case "ask": return 4
    case "work": return 3
    case "done": return 2
    case "idle": return 1
    default: return 0
    }
}

private weak var globalHotKeyDelegate: App?

final class FloatingWebView: WKWebView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class App: NSObject, NSApplicationDelegate, NSPopoverDelegate, WKScriptMessageHandler {
    var item: NSStatusItem!
    let pop = NSPopover()
    var web: WKWebView!
    var agents: [Agent] = []
    var usage: [String: Usage] = [:]
    var config: [String: Any] = [:]
    var prevState: [String: String] = [:]
    var prevH5: [String: Double] = [:]
    var angles: [String: Double] = [:]
    var anim: Timer?
    var cachedLocalClaude: Usage?
    var cachedLocalAgy: Usage?
    var cachedLocalGemini: Usage?
    var cachedLocalCodex: Usage?
    var lastLocalUsageScan: Double = 0
    var isScanningUsage: Bool = false
    let usageQueue = DispatchQueue(label: "io.github.spaceoffice.usage", qos: .utility)
    var claudeFileCache: [String: (mtime: Double, size: Int, entries: [(Double, Double, Int)], limit5h: (ts: Double, resetAt: Double?)?, limitWk: (ts: Double, resetAt: Double?)?)] = [:]
    var agyFileCache: [String: (mtime: Double, size: Int, entries: [(Double, Double, Int)])] = [:]
    var agyLimitCache: [String: (mtime: Double, size: Int, ts: Double, resetAt: Double)] = [:]
    var desktopLastActive: [String: Double] = [:]
    var lastCodexLogMtime: Double = 0
    var floatingPanel: NSPanel?
    var floatingWeb: WKWebView?
    var latestReplies: [String: String] = [:]
    var floatSaveTimer: Timer?
    var hotKeyRef: EventHotKeyRef?
    var gitBranchCache: [String: (String, Double)] = [:]
    var doneGlowUntil: Double = 0
    var connectedCache: [String: Bool] = [:]
    var lastIconStaticKey: String = ""
    var bannerPanel: NSPanel?
    var bannerTimer: Timer?
    var bannerTool: String?
    var bannerAgentId: String?
    var latestRelease: [String: Any]?
    var hasUpdate: Bool = false
    var appVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.4.0" }
    // Today's Voyage Time (active awake time of your Mac in Space World, persisted per day)
    var voyageDate: String = ""
    var voyageSec: Double = 0
    var lastVoyageTick: Double = Date().timeIntervalSince1970
    var lastVoyageSave: Double = 0
    var isSleeping: Bool = false
    var missionLogDate: String = ""
    var missionLog: [[String: Any]] = []

    func loadMissionLog() {
        let today = todayDayKey()
        missionLogDate = today
        if let j = readJSON(DATA.appendingPathComponent("mission_log.json")),
           (j["date"] as? String) == today,
           let items = j["items"] as? [[String: Any]] {
            missionLog = items
        } else {
            missionLog = []
        }
    }
    func saveMissionLog() {
        let obj: [String: Any] = ["date": missionLogDate, "items": missionLog]
        if let d = try? JSONSerialization.data(withJSONObject: obj) {
            try? d.write(to: DATA.appendingPathComponent("mission_log.json"))
        }
    }
    func appendMissionLog(kind: String, tool: String, project: String = "", branch: String = "", summary: String) {
        let today = todayDayKey()
        if today != missionLogDate { missionLogDate = today; missionLog = [] }
        let clean = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let entry: [String: Any] = [
            "t": Int(Date().timeIntervalSince1970),
            "kind": kind,
            "tool": tool,
            "project": project,
            "branch": branch,
            "summary": clean.count > 90 ? String(clean.prefix(89)) + "…" : clean
        ]
        missionLog.insert(entry, at: 0)
        if missionLog.count > 50 { missionLog = Array(missionLog.prefix(50)) }
        saveMissionLog()
    }

    func todayDayKey() -> String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }
    func loadVoyage() {
        let today = todayDayKey()
        voyageDate = today
        if let j = readJSON(DATA.appendingPathComponent("voyage.json")),
           (j["date"] as? String) == today,
           let s = num(j["sec"]), s >= 0 {
            voyageSec = s
        } else {
            voyageSec = 0
        }
        lastVoyageTick = Date().timeIntervalSince1970
    }
    func saveVoyage() {
        let obj: [String: Any] = ["date": voyageDate, "sec": Int(voyageSec)]
        if let d = try? JSONSerialization.data(withJSONObject: obj) {
            try? d.write(to: DATA.appendingPathComponent("voyage.json"))
        }
        lastVoyageSave = Date().timeIntervalSince1970
    }
    func updateVoyage(_ now: Double) {
        let today = todayDayKey()
        if today != voyageDate {
            voyageDate = today
            voyageSec = 0
            lastVoyageTick = now
            saveVoyage()
            return
        }
        if !isSleeping {
            let delta = max(0, min(5.0, now - lastVoyageTick))
            voyageSec += delta
        }
        lastVoyageTick = now
        if now - lastVoyageSave > 25 { saveVoyage() }
    }
    @objc func onWillSleep(_ n: Notification) {
        updateVoyage(Date().timeIntervalSince1970)
        isSleeping = true
        saveVoyage()
    }
    @objc func onDidWake(_ n: Notification) {
        isSleeping = false
        lastVoyageTick = Date().timeIntervalSince1970
    }
    func applicationWillTerminate(_ notification: Notification) {
        updateVoyage(Date().timeIntervalSince1970)
        saveVoyage()
    }

    func refreshConnected() {
        connectedCache = [
            "claude": claudeConnected(),
            "agy": agyConnected(),
            "gemini": geminiConnected(),
            "codex": codexConnected()
        ]
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        try? FM.createDirectory(at: DATA.appendingPathComponent("agents"), withIntermediateDirectories: true)
        try? FM.createDirectory(at: DATA.appendingPathComponent("usage"), withIntermediateDirectories: true)
        installScripts()
        config = readJSON(DATA.appendingPathComponent("config.json")) ?? [:]
        loadVoyage()
        loadMissionLog()
        let wnc = NSWorkspace.shared.notificationCenter
        wnc.addObserver(self, selector: #selector(onWillSleep), name: NSWorkspace.willSleepNotification, object: nil)
        wnc.addObserver(self, selector: #selector(onDidWake), name: NSWorkspace.didWakeNotification, object: nil)
        refreshConnected()
        item = NSStatusBar.system.statusItem(withLength: 30)
        item.button?.target = self
        item.button?.action = #selector(click)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(self, name: "spaceAction")
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 400, height: 420), configuration: cfg)
        if let u = Bundle.main.url(forResource: "office", withExtension: "html"),
           var comps = URLComponents(url: u, resolvingAgainstBaseURL: false) {
            comps.queryItems = [URLQueryItem(name: "mode", value: "dashboard")]
            if let du = comps.url {
                web.loadFileURL(du, allowingReadAccessTo: u.deletingLastPathComponent())
            }
        }
        let vc = NSViewController(); vc.view = web
        pop.contentViewController = vc
        pop.contentSize = NSSize(width: 400, height: 420)
        pop.behavior = .transient
        pop.delegate = self
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        registerGlobalHotKey()
        if floatingEnabled() { setupFloatingPanel() }
        tick()
        drawIcon()
        Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in self?.tick() }
        anim = Timer.scheduledTimer(withTimeInterval: 0.14, repeats: true) { [weak self] _ in self?.drawIcon() }
        // Check GitHub for new releases at launch + every 6 hours
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in self?.checkForUpdates(manual: false) }
        Timer.scheduledTimer(withTimeInterval: 21600, repeats: true) { [weak self] _ in self?.checkForUpdates(manual: false) }
    }

    func popoverDidClose(_ notification: Notification) {
        web.evaluateJavaScript("window.spaceVisible&&window.spaceVisible(false)")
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

    // MARK: JS -> Native actions
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let action = body["action"] as? String else { return }
        switch action {
        case "open":
            if let cwd = body["cwd"] as? String, !cwd.isEmpty, FM.fileExists(atPath: cwd) {
                NSWorkspace.shared.open(URL(fileURLWithPath: cwd))
            }
        case "focus":
            let tool = body["tool"] as? String ?? "claude"
            if let clip = body["text"] as? String, !clip.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(clip, forType: .string)
            }
            if let lk = body["logKind"] as? String, !lk.isEmpty {
                let ls = (body["logSummary"] as? String) ?? (body["text"] as? String) ?? ""
                let proj = (body["project"] as? String) ?? ""
                appendMissionLog(kind: lk, tool: tool, project: proj, summary: ls)
                push(force: true)
            }
            focusTool(tool)
        case "copyText":
            if let txt = body["text"] as? String, !txt.isEmpty {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(txt, forType: .string)
            }
        case "resize":
            if let h = num(body["height"]) {
                let clamped = max(340, min(640, CGFloat(h)))
                if abs(pop.contentSize.height - clamped) > 1 {
                    pop.contentSize = NSSize(width: 400, height: clamped)
                }
            }
        case "connect":
            let tool = body["tool"] as? String ?? "claude"
            switch tool {
            case "agy": connectAgy()
            case "gemini": connectGemini()
            case "codex": connectCodex()
            default: connectClaude()
            }
        case "clearOff":
            clearOffline()
        case "ackVersion":
            config["seenVersion"] = appVersion
            if let d = try? JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .withoutEscapingSlashes]) {
                try? d.write(to: DATA.appendingPathComponent("config.json"))
            }
            push(force: true)
        case "updateNow":
            performUpdate()
        case "focusInput":
            NSApp.activate(ignoringOtherApps: true)
            web.window?.makeKeyAndOrderFront(nil)
            web.window?.makeFirstResponder(web)
        case "toggleFloatingLayer":
            let next = floatingLayer() == "pip" ? "desktop" : "pip"
            config["floatingLayer"] = next
            saveConfig()
            applyFloatingLayer()
            push(force: true)
        case "toggleFloatingCollapse":
            if !floatingEnabled() {
                config["floatingEnabled"] = true
                config["floatingCollapsed"] = false
                saveConfig()
                setupFloatingPanel()
                push(force: true)
                break
            }
            let next = !floatingCollapsed()
            config["floatingCollapsed"] = next
            saveConfig()
            applyFloatingFrame(animated: true)
            push(force: true)
        case "setFloatingZoom":
            if let z = num(body["zoom"]) {
                config["floatingZoom"] = max(0.55, min(1.50, z))
                scheduleSaveFloatingState()
            }
        case "commitFloatingZoom":
            if let z = num(body["zoom"]) {
                config["floatingZoom"] = max(0.55, min(1.50, z))
                applyFloatingFrame(animated: true)
                saveConfig()
                push(force: true)
            }
        case "toggleFloatingGhost":
            let next = !floatingGhost()
            config["floatingGhost"] = next
            saveConfig()
            applyFloatingGhost()
            push(force: true)
        case "closePopover":
            if pop.isShown { pop.performClose(nil) }
        case "resizeFloatingDelta":
            if let dx = num(body["dx"]), let dy = num(body["dy"]), !floatingCollapsed() {
                let cur = floatingZoom()
                let delta = (dx - dy) / 560.0
                let clamped = max(0.55, min(1.85, cur + delta))
                config["floatingZoom"] = clamped
                applyFloatingFrame(animated: false)
                scheduleSaveFloatingState()
            }
        case "cycleFloatingScale":
            let cur = floatingZoom()
            let next: Double = cur < 0.85 ? 1.0 : (cur < 1.25 ? 1.35 : 0.72)
            config["floatingZoom"] = next
            saveConfig()
            applyFloatingFrame(animated: true)
            push(force: true)
        case "startDrag":
            if let fp = floatingPanel, let ev = NSApp.currentEvent {
                fp.performDrag(with: ev)
                scheduleSaveFloatingPos(fp.frame.origin)
            }
        case "moveFloating":
            if let fp = floatingPanel, let dx = num(body["dx"]), let dy = num(body["dy"]) {
                var o = fp.frame.origin
                o.x += CGFloat(dx)
                o.y -= CGFloat(dy)
                fp.setFrameOrigin(o)
                scheduleSaveFloatingPos(o)
            }
        case "openPopover":
            openPopoverMenu(selectAgentId: body["agentId"] as? String)
        case "hideFloating":
            config["floatingEnabled"] = false
            saveConfig()
            hideFloatingPanel()
        default: break
        }
    }

    // MARK: live Claude sessions (~/.claude/sessions/*.json)
    func readLiveClaudeSessions() -> [String: [String: Any]] {
        let dir = HOME.appendingPathComponent(".claude/sessions")
        let files = (try? FM.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        var out: [String: [String: Any]] = [:]
        for f in files where f.pathExtension == "json" {
            guard let j = readJSON(f),
                  let pid = (j["pid"] as? NSNumber)?.intValue, pidAlive(pid),
                  let rawSid = j["sessionId"] as? String, !rawSid.isEmpty else { continue }
            let sid = shortSid(rawSid)
            if !sid.isEmpty { out[sid] = j }
        }
        return out
    }

    // MARK: data — track all sessions, aggregate into 1 clean planet per tool
    func tick() {
        let now = Date().timeIntervalSince1970
        updateVoyage(now)
        let liveClaude = readLiveClaudeSessions()
        let dir = DATA.appendingPathComponent("agents")
        let files = (try? FM.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        var sessions: [SessionInfo] = []
        var seenClaudeSids: Set<String> = []

        for f in files where f.pathExtension == "json" {
            guard let j = readJSON(f) else { continue }
            let id = f.deletingPathExtension().lastPathComponent
            let tool = (j["tool"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (id.components(separatedBy: "__").first ?? id)
            let sid = j["sid"] as? String ?? (id.contains("__") ? id.components(separatedBy: "__").last ?? "" : "")
            if id == "claude" && !liveClaude.isEmpty {
                try? FM.removeItem(at: f)
                continue
            }
            var st = j["state"] as? String ?? "off"
            let t = num(j["t"]) ?? 0
            let on = num(j["on"]) ?? 0
            let workAt = num(j["work_at"]) ?? 0
            let workSec = num(j["work_sec"]) ?? 0
            let doneCnt = (j["done_cnt"] as? NSNumber)?.intValue ?? 0
            let toolCnt = (j["tool_cnt"] as? NSNumber)?.intValue ?? 0
            var cwd = j["cwd"] as? String ?? ""
            var proj = (j["project"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? (cwd.isEmpty ? "" : URL(fileURLWithPath: cwd).lastPathComponent)
            var title = ""
            var entry = ""
            if tool == "claude", let ls = liveClaude[sid] {
                seenClaudeSids.insert(sid)
                if let n = ls["name"] as? String, !n.isEmpty { title = n }
                if cwd.isEmpty, let c = ls["cwd"] as? String, !c.isEmpty {
                    cwd = c; proj = URL(fileURLWithPath: c).lastPathComponent
                }
                if let ep = ls["entrypoint"] as? String {
                    entry = ep.contains("desktop") ? "Desktop" : "CLI"
                }
            }
            if st == "done", t > 0, now - t > 15 { st = "idle" }
            if st != "off", t > 0, now - t > 64800 { st = "off" }
            if st == "off", t > 0, now - t > 3600 {
                try? FM.removeItem(at: f)
                continue
            }
            let rawLog = (j["tool_log"] as? String ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty }
            let lt = j["last_tool"] as? String ?? ""
            let tlog = rawLog.isEmpty ? (lt.isEmpty ? [] : [lt]) : rawLog
            sessions.append(SessionInfo(
                id: id, tool: tool, sid: sid, state: st, t: t, on: on,
                workAt: workAt, workSec: workSec, doneCnt: doneCnt, toolCnt: toolCnt,
                cwd: cwd, project: proj, title: title, entry: entry,
                task: j["task"] as? String ?? "", ask: j["ask"] as? String ?? "",
                lastTool: lt, branch: gitBranch(for: cwd), toolLog: tlog
            ))
        }

        for (sid, ls) in liveClaude where !seenClaudeSids.contains(sid) {
            let cwd = ls["cwd"] as? String ?? ""
            let proj = cwd.isEmpty ? "" : URL(fileURLWithPath: cwd).lastPathComponent
            let title = ls["name"] as? String ?? ""
            let ep = (ls["entrypoint"] as? String ?? "").contains("desktop") ? "Desktop" : "CLI"
            let started = (num(ls["startedAt"]) ?? (now * 1000)) / 1000
            let updated = (num(ls["updatedAt"]) ?? (now * 1000)) / 1000
            let rawSt = (ls["status"] as? String ?? "idle").lowercased()
            let st = (rawSt == "running" || rawSt == "busy" || rawSt == "working") ? "work" : "idle"
            sessions.append(SessionInfo(
                id: "claude__\(sid)", tool: "claude", sid: sid, state: st, t: updated, on: started,
                workAt: st == "work" ? updated : 0, workSec: 0, doneCnt: 0, toolCnt: 0,
                cwd: cwd, project: proj, title: title, entry: ep,
                task: "", ask: "", lastTool: "", branch: gitBranch(for: cwd), toolLog: []
            ))
        }

        // Desktop app presence fallback (Gemini.app, ChatGPT.app / Codex.app, Claude.app)
        // Automatically shows Gemini / GPT / Claude in Space Office whenever their macOS desktop app is running!
        let desktopMap: [(String, [String], String)] = [
            ("gemini", ["com.google.GeminiMacOS"], "Gemini 앱"),
            ("codex", ["com.openai.codex", "com.openai.chat"], "GPT 앱"),
            ("claude", ["com.anthropic.claudefordesktop"], "Claude 앱")
        ]
        let running = NSWorkspace.shared.runningApplications
        let activeHookTools = Set(sessions.filter { $0.state != "off" }.map { $0.tool })
        let busyHookTools = Set(sessions.filter { $0.state == "work" || $0.state == "ask" }.map { $0.tool })
        for (tool, bids, labelName) in desktopMap {
            if let app = running.first(where: { app in
                guard let bid = app.bundleIdentifier else { return false }
                return bids.contains(bid) && !app.isTerminated
            }) {
                let onAt = app.launchDate?.timeIntervalSince1970 ?? now
                if app.isActive { desktopLastActive[tool] = now }
                let recentlyActive = (now - (desktopLastActive[tool] ?? 0)) < 60
                let codexLogBusy = (tool == "codex" && now - lastCodexLogMtime < 25)
                let isWorking = app.isActive || recentlyActive || codexLogBusy
                if activeHookTools.contains(tool) {
                    // Even when hook sessions exist (e.g. idle/done Claude Code), reflect active Desktop app usage!
                    if isWorking && !busyHookTools.contains(tool) {
                        sessions.append(SessionInfo(
                            id: "\(tool)__desktop", tool: tool, sid: "desktop", state: "work", t: now, on: onAt,
                            workAt: desktopLastActive[tool] ?? now, workSec: 0, doneCnt: 0, toolCnt: 0,
                            cwd: "", project: labelName, title: "\(labelName) 사용 중", entry: "Desktop",
                            task: "", ask: "", lastTool: ""
                        ))
                    }
                    continue
                }
                let st = isWorking ? "work" : "idle"
                sessions.append(SessionInfo(
                    id: "\(tool)__desktop", tool: tool, sid: "desktop", state: st, t: now, on: onAt,
                    workAt: isWorking ? (desktopLastActive[tool] ?? now) : 0, workSec: 0, doneCnt: 0, toolCnt: 0,
                    cwd: "", project: labelName, title: isWorking ? "\(labelName) 사용 중" : "", entry: "Desktop",
                    task: "", ask: "", lastTool: ""
                ))
            }
        }

        // Group sessions by tool -> 1 clean planet per AI tool!
        let grouped = Dictionary(grouping: sessions, by: { $0.tool })
        var aggregated: [Agent] = []
        for (tool, group) in grouped {
            let sorted = group.sorted { a, b in
                let ra = stateRank(a.state), rb = stateRank(b.state)
                if ra != rb { return ra > rb }
                return a.t > b.t
            }
            guard let lead = sorted.first else { continue }
            let active = sorted.filter { $0.state != "off" }
            let oldestOn = active.compactMap { $0.on > 0 ? $0.on : nil }.min() ?? lead.on
            let latestT = sorted.map { $0.t }.max() ?? lead.t
            let totalWorkSec = sorted.reduce(0.0) { $0 + $1.workSec }
            let totalDone = sorted.reduce(0) { $0 + $1.doneCnt }
            let totalTools = sorted.reduce(0) { $0 + $1.toolCnt }
            let activeWorkAt = sorted.first(where: { $0.state == "work" && $0.workAt > 0 })?.workAt ?? 0
            aggregated.append(Agent(
                id: tool, tool: tool, state: lead.state, t: latestT, on: oldestOn,
                workAt: activeWorkAt, workSec: totalWorkSec, doneCnt: totalDone, toolCnt: totalTools,
                cwd: lead.cwd, project: lead.project, title: lead.title, entry: lead.entry,
                task: lead.task, ask: lead.ask, lastTool: lead.lastTool,
                sessions: active.isEmpty ? Array(sorted.prefix(3)) : active
            ))
        }

        agents = aggregated.sorted { a, b in
            let ao = TOOL_ORDER.firstIndex(of: a.tool) ?? 9
            let bo = TOOL_ORDER.firstIndex(of: b.tool) ?? 9
            if ao != bo { return ao < bo }
            return a.tool < b.tool
        }

        usage = [:]
        for tool in TOOL_ORDER {
            if let j = readJSON(DATA.appendingPathComponent("usage/\(tool).json")) {
                var u = Usage(h5: num(j["h5"]), r5: num(j["r5"]), wk: num(j["wk"]), rw: num(j["rw"]), est: false)
                if let r = u.r5, r < now { u.h5 = 0; u.r5 = nil }
                if let rw = u.rw, rw < now { u.wk = 0; u.rw = nil }
                if u.h5 != nil || u.wk != nil { usage[tool] = u }
            }
        }
        // Background fast local 5h+7d token scan for all 4 tools (every 8s or on-demand)
        let needClaude = usage["claude"]?.h5 == nil
        let needAgy = usage["agy"]?.h5 == nil
        let needGemini = usage["gemini"]?.h5 == nil
        let needCodex = usage["codex"]?.h5 == nil
        if needClaude || needAgy || needGemini || needCodex {
            if !isScanningUsage && now - lastLocalUsageScan >= 8 {
                triggerUsageScan(now: now, needClaude: needClaude, needAgy: needAgy, needGemini: needGemini, needCodex: needCodex)
            }
            if needClaude, let c = cachedLocalClaude { usage["claude"] = c }
            if needAgy, let a = cachedLocalAgy { usage["agy"] = a }
            if needGemini, let g = cachedLocalGemini { usage["gemini"] = g }
            if needCodex, let x = cachedLocalCodex { usage["codex"] = x }
        }
        // If Gemini or Codex is currently present in Space Office with no local token logs yet, show clean 0% used bar
        for tool in ["gemini", "codex"] {
            if usage[tool] == nil && agents.contains(where: { $0.tool == tool && $0.state != "off" }) {
                usage[tool] = Usage(h5: 0, r5: nil, wk: nil, rw: nil, est: true, tokens: 0)
            }
        }
        notifyChanges()
        push()
    }

    func triggerUsageScan(now: Double, needClaude: Bool, needAgy: Bool, needGemini: Bool = true, needCodex: Bool = true) {
        guard !isScanningUsage else { return }
        isScanningUsage = true
        lastLocalUsageScan = now
        let plan = claudePlan()
        let agyReset = config["agyWeeklyResetAt"] as? Double
        let agyBudget = config["agyWeeklyBudget"] as? Double
        let agyCalibUsed = config["agyCalibUsedPct"] as? Double
        let weekStart = weeklyWindowStart(now: now)
        usageQueue.async { [weak self] in
            let estC = needClaude ? self?.estimateLocalClaudeUsage(now: now, plan: plan, weekStart: weekStart) : nil
            let estA = needAgy ? self?.estimateLocalAgyUsage(now: now, resetAt: agyReset, budget: agyBudget, calibUsed: agyCalibUsed) : nil
            let estG = needGemini ? self?.estimateLocalGeminiUsage(now: now) : nil
            let estX = needCodex ? self?.estimateLocalCodexUsage(now: now) : nil
            let replies = self?.scanLatestReplies(now: now) ?? [:]
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let c = estC { self.cachedLocalClaude = c }
                if let a = estA { self.cachedLocalAgy = a }
                if let g = estG { self.cachedLocalGemini = g }
                if let x = estX { self.cachedLocalCodex = x }
                for (k, v) in replies where !v.isEmpty { self.latestReplies[k] = v }
                self.isScanningUsage = false
                if self.usage["claude"]?.h5 == nil, let c = self.cachedLocalClaude { self.usage["claude"] = c }
                if self.usage["agy"]?.h5 == nil, let a = self.cachedLocalAgy { self.usage["agy"] = a }
                if self.usage["gemini"]?.h5 == nil, let g = self.cachedLocalGemini { self.usage["gemini"] = g }
                if self.usage["codex"]?.h5 == nil, let x = self.cachedLocalCodex { self.usage["codex"] = x }
                self.push()
            }
        }
    }

    func estimateLocalCodexUsage(now: Double) -> Usage? {
        let root = HOME.appendingPathComponent(".codex/sessions")
        guard let en = FM.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles]) else { return nil }
        let cut5 = now - 18000
        let cut7 = now - 7 * 86400
        var latestFile: (URL, Double)?
        var recentFiles: [URL] = []
        for case let f as URL in en where f.pathExtension == "jsonl" {
            let mt = (try? f.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate?.timeIntervalSince1970 ?? 0
            if latestFile == nil || mt > latestFile!.1 { latestFile = (f, mt) }
            if mt >= cut7 { recentFiles.append(f) }
        }
        if let lf = latestFile {
            DispatchQueue.main.async { [weak self] in self?.lastCodexLogMtime = lf.1 }
        }
        if recentFiles.isEmpty, let lf = latestFile { recentFiles = [lf.0] }
        guard !recentFiles.isEmpty else { return nil }

        let isoFmt = ISO8601DateFormatter()
        isoFmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoFmt2 = ISO8601DateFormatter()
        isoFmt2.formatOptions = [.withInternetDateTime]

        var h5Exact: Double?
        var r5Exact: Double?
        var wkExact: Double?
        var rwExact: Double?
        var bestTs: Double = 0
        var w5: Double = 0
        var rawTok5: Int = 0
        var oldest5: Double?

        for f in recentFiles {
            guard let text = try? String(contentsOf: f, encoding: .utf8) else { continue }
            for lineSub in text.split(separator: "\n") {
                guard lineSub.contains("\"token_count\"") else { continue }
                let tsStr = fastStr(lineSub, key: "\"timestamp\":\"") ?? ""
                let ts = (isoFmt.date(from: tsStr) ?? isoFmt2.date(from: tsStr))?.timeIntervalSince1970 ?? 0
                if ts >= cut5 {
                    let slice: Substring = {
                        if let r = lineSub.range(of: "\"last_token_usage\"") { return lineSub[r.upperBound...] }
                        return lineSub
                    }()
                    let inp = fastNum(slice, key: "\"input_tokens\":")
                    let cached = fastNum(slice, key: "\"cached_input_tokens\":")
                    let out = fastNum(slice, key: "\"output_tokens\":")
                    let uncached = max(0, inp - cached)
                    let w = uncached + cached * 0.1 + out * 4.0
                    if w > 0 {
                        w5 += w
                        rawTok5 += Int(inp + out)
                        if oldest5 == nil || ts < oldest5! { oldest5 = ts }
                    }
                }
                if ts >= bestTs && lineSub.contains("\"rate_limits\""),
                   let data = String(lineSub).data(using: .utf8),
                   let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let payload = obj["payload"] as? [String: Any],
                   let rl = payload["rate_limits"] as? [String: Any] {
                    bestTs = ts
                    for slot in ["primary", "secondary"] {
                        guard let w = rl[slot] as? [String: Any],
                              let pct = num(w["used_percent"]),
                              let mins = num(w["window_minutes"]) else { continue }
                        let rst = num(w["resets_at"])
                        let expired = (rst != nil && rst! < now)
                        let val = expired ? 0.0 : min(100, max(0, pct))
                        if mins <= 360 {
                            h5Exact = val; r5Exact = expired ? nil : rst
                        } else {
                            wkExact = val; rwExact = expired ? nil : rst
                        }
                    }
                }
            }
        }
        let hasExact = (h5Exact != nil || wkExact != nil)
        let h5Val: Double? = h5Exact ?? (wkExact != nil ? nil : min(99.0, (w5 / 10_000_000.0) * 100.0))
        let r5Val = r5Exact ?? (h5Val != nil && oldest5 != nil ? oldest5! + 18000 : nil)
        let isEst = !hasExact
        if h5Exact == nil && wkExact == nil && w5 <= 0 { return nil }
        let limKind: String? = (h5Val ?? 0) >= 100 ? "5h" : ((wkExact ?? 0) >= 100 ? "weekly" : nil)
        return Usage(h5: h5Val, r5: r5Val, wk: wkExact, rw: rwExact, est: isEst, tokens: rawTok5 > 0 ? rawTok5 : nil, limitKind: limKind)
    }

    func estimateLocalGeminiUsage(now: Double) -> Usage? {
        let root = HOME.appendingPathComponent(".gemini/tmp")
        guard let en = FM.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles]) else { return nil }
        let cut5 = now - 18000
        let cut7 = now - 7 * 86400
        let isoFmt = ISO8601DateFormatter()
        isoFmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoFmt2 = ISO8601DateFormatter()
        isoFmt2.formatOptions = [.withInternetDateTime]

        var tok5: Double = 0
        var tok7: Double = 0
        var oldest5: Double?
        var oldest7: Double?
        var found = false

        for case let f as URL in en where f.pathExtension == "json" && f.lastPathComponent.hasPrefix("session-") {
            let mt = (try? f.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate?.timeIntervalSince1970 ?? 0
            if mt < cut7 { continue }
            guard let data = try? Data(contentsOf: f),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let msgs = obj["messages"] as? [[String: Any]] else { continue }
            for m in msgs {
                guard let tok = m["tokens"] as? [String: Any] else { continue }
                let inp = num(tok["input"]) ?? 0
                let out = num(tok["output"]) ?? 0
                let th = num(tok["thoughts"]) ?? 0
                let cached = num(tok["cached"]) ?? 0
                let w = max(0, inp - cached) + cached * 0.1 + (out + th) * 4.0
                if w <= 0 { continue }
                let tsStr = m["timestamp"] as? String ?? ""
                let ts = (isoFmt.date(from: tsStr) ?? isoFmt2.date(from: tsStr))?.timeIntervalSince1970 ?? mt
                if ts >= cut7 {
                    found = true
                    tok7 += w
                    if oldest7 == nil || ts < oldest7! { oldest7 = ts }
                }
                if ts >= cut5 {
                    tok5 += w
                    if oldest5 == nil || ts < oldest5! { oldest5 = ts }
                }
            }
        }
        guard found else { return nil }
        let h5 = min(100, (tok5 / 12_000_000.0) * 100.0)
        let wk = min(100, (tok7 / 80_000_000.0) * 100.0)
        return Usage(h5: h5, r5: oldest5 != nil ? oldest5! + 18000 : nil, wk: wk, rw: oldest7 != nil ? oldest7! + 7 * 86400 : nil, est: true, tokens: tok5 > 0 ? Int(tok5) : nil)
    }

    func estimateLocalAgyUsage(now: Double, resetAt: Double?, budget: Double?, calibUsed: Double?) -> Usage? {
        let root = HOME.appendingPathComponent(".gemini/antigravity/brain")
        guard let convDirs = try? FM.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else { return nil }
        let cut5 = now - 18000
        let cut7 = now - 7 * 86400
        let isoFmt = ISO8601DateFormatter()
        isoFmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoFmt2 = ISO8601DateFormatter()
        isoFmt2.formatOptions = [.withInternetDateTime]

        var w5: Double = 0, w7: Double = 0
        var tok5: Int = 0
        var oldest5: Double? = nil, oldest7: Double? = nil
        var turns5 = 0, turns7 = 0
        var seenPaths = Set<String>()
        var allE: [(Double, Double)] = []

        for d in convDirs {
            let f = d.appendingPathComponent(".system_generated/logs/transcript.jsonl")
            guard let rv = try? f.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]),
                  let m = rv.contentModificationDate else { continue }
            let mtime = m.timeIntervalSince1970
            if mtime < cut7 { continue }
            let size = rv.fileSize ?? 0
            let path = f.path
            seenPaths.insert(path)

            let entries: [(Double, Double, Int)]
            if let cached = agyFileCache[path], cached.mtime == mtime && cached.size == size {
                entries = cached.entries
            } else {
                var parsed: [(Double, Double, Int)] = []
                if let text = try? String(contentsOf: f, encoding: .utf8) {
                    for line in text.split(separator: "\n") {
                        // Only count actual model planner responses (skip tool outputs mentioning "input_tokens")
                        guard line.contains("\"PLANNER_RESPONSE\""),
                              line.contains("\"input_tokens\"") || line.contains("\"output_tokens\""),
                              let tsStr = fastStr(line, key: "\"created_at\":\"") else { continue }
                        let ts = (isoFmt.date(from: tsStr) ?? isoFmt2.date(from: tsStr))?.timeIntervalSince1970 ?? 0
                        guard ts >= cut7 else { continue }
                        let inp = fastNum(line, key: "\"input_tokens\":")
                        let out = fastNum(line, key: "\"output_tokens\":")
                        let cr = fastNum(line, key: "\"cache_read_tokens\":")
                        if inp == 0 && out == 0 && cr == 0 { continue }
                        let w = out * 5.0 + inp + cr * 0.1
                        parsed.append((ts, w, Int(inp + out)))
                    }
                }
                agyFileCache[path] = (mtime, size, parsed)
                entries = parsed
                // Real quota exhaustion: "You have exhausted your capacity ... quota will reset after 1h0m28s"
                var lim: (Double, Double)? = nil
                if let text = try? String(contentsOf: f, encoding: .utf8), text.contains("exhausted your capacity") {
                    for line in text.split(separator: "\n") where line.contains("exhausted your capacity") {
                        guard let tsStr = fastStr(line, key: "\"created_at\":\""),
                              let ts = (isoFmt.date(from: tsStr) ?? isoFmt2.date(from: tsStr))?.timeIntervalSince1970,
                              let r = line.range(of: "reset after ") else { continue }
                        let tail = line[r.upperBound...].prefix(16)
                        var secs = 0.0, cur = 0.0
                        for ch in tail {
                            if let d = ch.wholeNumberValue { cur = cur * 10 + Double(d) }
                            else if ch == "h" { secs += cur * 3600; cur = 0 }
                            else if ch == "m" { secs += cur * 60; cur = 0 }
                            else if ch == "s" { secs += cur; cur = 0; break }
                            else { break }
                        }
                        if secs > 0, lim == nil || ts >= lim!.0 { lim = (ts, ts + secs) }
                    }
                }
                if let l = lim { agyLimitCache[path] = (mtime, size, l.0, l.1) } else { agyLimitCache.removeValue(forKey: path) }
            }

            for (ts, w, raw) in entries {
                allE.append((ts, w))
                if ts >= cut7 {
                    w7 += w; turns7 += 1
                    if oldest7 == nil || ts < oldest7! { oldest7 = ts }
                }
                if ts >= cut5 {
                    w5 += w; tok5 += raw; turns5 += 1
                    if oldest5 == nil || ts < oldest5! { oldest5 = ts }
                }
            }
        }
        for k in agyFileCache.keys where !seenPaths.contains(k) { agyFileCache.removeValue(forKey: k) }

        for k in agyLimitCache.keys where !seenPaths.contains(k) { agyLimitCache.removeValue(forKey: k) }
        var newestOk: Double = 0
        for (_, c) in agyFileCache { for e in c.entries where e.0 > newestOk { newestOk = e.0 } }
        if let lim = agyLimitCache.values.max(by: { $0.ts < $1.ts }), lim.resetAt > now, lim.ts >= newestOk - 600 {
            return Usage(h5: 100, r5: lim.resetAt, wk: turns7 > 0 ? min(99.0, max(1.0, (w7 / 80_000_000.0) * 100.0)) : 0, rw: nil, est: false, tokens: tok5 > 0 ? tok5 : nil, limitKind: "5h")
        }
        guard turns7 > 0 else { return Usage(h5: 0, r5: nil, wk: 0, rw: nil, est: true, tokens: 0) }
        let pct5 = turns5 > 0 ? min(99.0, max(1.0, (w5 / 12_000_000.0) * 100.0)) : 0.0
        // Weekly: if the user synced it with Antigravity's own Usage panel, count from the real weekly window.
        if var rst = resetAt {
            while rst <= now { rst += 7 * 86400 }
            let wWin = allE.filter { $0.0 >= rst - 7 * 86400 }.reduce(0.0) { $0 + $1.1 }
            var bud = budget ?? 0
            if let used = calibUsed, used > 0, wWin > 0 {
                bud = wWin / (used / 100.0)
                DispatchQueue.main.async { [weak self] in
                    self?.config["agyWeeklyBudget"] = bud; self?.config.removeValue(forKey: "agyCalibUsedPct"); self?.saveConfig()
                }
            }
            if bud > 0 {
                return Usage(h5: pct5, r5: oldest5.map { $0 + 18000 }, wk: min(99.9, wWin / bud * 100.0), rw: rst, est: false, tokens: tok5 > 0 ? tok5 : nil)
            }
        }
        let pct7 = min(99.0, max(1.0, (w7 / 80_000_000.0) * 100.0))
        return Usage(
            h5: pct5, r5: oldest5.map { $0 + 18000 },
            wk: pct7, rw: oldest7.map { $0 + 7 * 86400 },
            est: true, tokens: tok5 > 0 ? tok5 : nil
        )
    }

    /// Parse Claude rate-limit reset strings like "resets 12am (Asia/Seoul)", "resets 1:20pm (Asia/Seoul)", "resets Dec 5, 12am (Asia/Seoul)"
    func parseClaudeResetTime(_ text: String, after refTs: Double) -> Double? {
        guard let rRange = text.range(of: "resets ", options: .caseInsensitive) else { return nil }
        let tail = String(text[rRange.upperBound...])
        // Extract optional timezone in parentheses, e.g. "(Asia/Seoul)"
        var tz = TimeZone.current
        if let lp = tail.firstIndex(of: "("), let rp = tail[lp...].firstIndex(of: ")") {
            let tzId = String(tail[tail.index(after: lp)..<rp]).trimmingCharacters(in: .whitespaces)
            if let parsedTz = TimeZone(identifier: tzId) { tz = parsedTz }
        }
        // Match time like "12am", "1:20am", "10pm"
        let pattern = #"(\d{1,2})(?::(\d{2}))?\s*(am|pm)"#
        guard let rx = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let m = rx.firstMatch(in: tail, range: NSRange(tail.startIndex..., in: tail)),
              let hRange = Range(m.range(at: 1), in: tail),
              let apRange = Range(m.range(at: 3), in: tail),
              var hour = Int(tail[hRange]) else { return nil }
        let minute: Int = {
            if m.range(at: 2).location != NSNotFound, let mRange = Range(m.range(at: 2), in: tail) {
                return Int(tail[mRange]) ?? 0
            }
            return 0
        }()
        let ap = tail[apRange].lowercased()
        if ap == "am" { if hour == 12 { hour = 0 } }
        else if ap == "pm" { if hour != 12 { hour += 12 } }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let refDate = Date(timeIntervalSince1970: refTs)
        var comps = cal.dateComponents([.year, .month, .day], from: refDate)

        // Optional explicit month + day (e.g. "Dec 5" or "Jan 12")
        let monthNames = ["jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6,
                          "jul": 7, "aug": 8, "sep": 9, "oct": 10, "nov": 11, "dec": 12]
        let datePat = #"\b(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\s+(\d{1,2})\b"#
        var hasExplicitDate = false
        if let drx = try? NSRegularExpression(pattern: datePat, options: .caseInsensitive),
           let dm = drx.firstMatch(in: tail, range: NSRange(tail.startIndex..., in: tail)),
           let moR = Range(dm.range(at: 1), in: tail),
           let dyR = Range(dm.range(at: 2), in: tail),
           let mo = monthNames[tail[moR].lowercased().prefix(3).description],
           let dy = Int(tail[dyR]) {
            comps.month = mo
            comps.day = dy
            hasExplicitDate = true
        }
        comps.hour = hour
        comps.minute = minute
        comps.second = 0

        guard var target = cal.date(from: comps) else { return nil }
        if target.timeIntervalSince1970 <= refTs {
            if hasExplicitDate {
                target = cal.date(byAdding: .year, value: 1, to: target) ?? target
            } else {
                target = cal.date(byAdding: .day, value: 1, to: target) ?? target
            }
        }
        return target.timeIntervalSince1970
    }

    /// Start of the current weekly window (most recent configured weekday/hour), or nil → sliding 7 days.
    func weeklyWindowStart(now: Double) -> Double? {
        guard let wd = config["weeklyResetWeekday"] as? Int, let hr = config["weeklyResetHour"] as? Int else { return nil }
        var c = DateComponents(); c.weekday = wd; c.hour = hr; c.minute = 0; c.second = 0
        return Calendar.current.nextDate(after: Date(timeIntervalSince1970: now + 1), matching: c, matchingPolicy: .nextTime, direction: .backward)?.timeIntervalSince1970
    }
    func claudePlan() -> String { (config["claudePlan"] as? String) ?? "pro" }
    func estimateLocalClaudeUsage(now: Double, plan: String, weekStart: Double?) -> Usage? {
        let root = HOME.appendingPathComponent(".claude/projects")
        guard let en = FM.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey], options: [.skipsHiddenFiles]) else { return nil }
        let cut7 = now - 7 * 86400
        let isoFmt = ISO8601DateFormatter()
        isoFmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoFmt2 = ISO8601DateFormatter()
        isoFmt2.formatOptions = [.withInternetDateTime]

        var w5: Double = 0, w7: Double = 0
        var tok5: Int = 0
        var oldest5: Double? = nil, oldest7: Double? = nil
        var newestOkTs: Double = 0
        var latest5hLim: (ts: Double, resetAt: Double?)? = nil
        var latestWkLim: (ts: Double, resetAt: Double?)? = nil
        var allEntries: [(Double, Double, Int)] = []
        var turns5 = 0, turns7 = 0
        var seenPaths = Set<String>()

        for case let f as URL in en where f.pathExtension == "jsonl" {
            let rv = try? f.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            let mtime = rv?.contentModificationDate?.timeIntervalSince1970 ?? 0
            if mtime < cut7 { continue }
            let size = rv?.fileSize ?? 0
            let path = f.path
            seenPaths.insert(path)

            let entries: [(Double, Double, Int)]
            let fLim5: (ts: Double, resetAt: Double?)?
            let fLimW: (ts: Double, resetAt: Double?)?
            if let cached = claudeFileCache[path], cached.mtime == mtime && cached.size == size {
                entries = cached.entries
                fLim5 = cached.limit5h
                fLimW = cached.limitWk
            } else {
                // Deduplicate streaming/multi-block chunks by message.id (or requestId) to avoid 2x-3x overcounting!
                var byMsg: [String: (ts: Double, w: Double, out: Double, raw: Int)] = [:]
                var fallbackIdx = 0
                var found5: (ts: Double, resetAt: Double?)? = nil
                var foundW: (ts: Double, resetAt: Double?)? = nil
                if let text = try? String(contentsOf: f, encoding: .utf8) {
                    for line in text.split(separator: "\n") {
                        // Detect real Claude Code rate_limit error messages (e.g. "You've hit your weekly limit · resets 12am (Asia/Seoul)")
                        if line.contains("\"error\":\"rate_limit\"") || (line.contains("\"isApiErrorMessage\":true") && line.contains("hit your")) {
                            if let tsStr = fastStr(line, key: "\"timestamp\":\""),
                               let ts = (isoFmt.date(from: tsStr) ?? isoFmt2.date(from: tsStr))?.timeIntervalSince1970,
                               ts >= cut7 {
                                let lineStr = String(line)
                                let low = lineStr.lowercased()
                                let resetAt = parseClaudeResetTime(lineStr, after: ts)
                                if low.contains("weekly") {
                                    if foundW == nil || ts >= foundW!.ts { foundW = (ts, resetAt) }
                                } else {
                                    if found5 == nil || ts >= found5!.ts { found5 = (ts, resetAt) }
                                }
                            }
                            continue
                        }
                        guard line.contains("\"usage\""),
                              let tsStr = fastStr(line, key: "\"timestamp\":\"") else { continue }
                        let ts = (isoFmt.date(from: tsStr) ?? isoFmt2.date(from: tsStr))?.timeIntervalSince1970 ?? 0
                        guard ts >= cut7 else { continue }
                        let inp = fastNum(line, key: "\"input_tokens\":")
                        let out = fastNum(line, key: "\"output_tokens\":")
                        let cw = fastNum(line, key: "\"cache_creation_input_tokens\":")
                        let cr = fastNum(line, key: "\"cache_read_input_tokens\":")
                        let baseW = out * 5.0 + cw * 1.25 + inp + cr * 0.1
                        guard baseW > 0 else { continue }

                        let model = (fastStr(line, key: "\"model\":\"") ?? "").lowercased()
                        let mult: Double = model.contains("opus") ? 3.0 : (model.contains("haiku") ? 0.25 : 1.0)
                        let w = baseW * mult
                        let raw = Int(inp + out + cw)

                        let key: String
                        if let mid = fastStr(line, key: "\"id\":\"msg_") {
                            key = "m:\(mid)"
                        } else if let rid = fastStr(line, key: "\"requestId\":\"") {
                            key = "r:\(rid)"
                        } else {
                            fallbackIdx += 1
                            key = "u:\(fallbackIdx)"
                        }

                        if let prev = byMsg[key] {
                            if out >= prev.out { byMsg[key] = (ts, w, out, raw) }
                        } else {
                            byMsg[key] = (ts, w, out, raw)
                        }
                    }
                }
                let parsed = byMsg.values.map { ($0.ts, $0.w, $0.raw) }
                claudeFileCache[path] = (mtime, size, parsed, found5, foundW)
                entries = parsed
                fLim5 = found5
                fLimW = foundW
            }

            if let l5 = fLim5, (latest5hLim == nil || l5.ts > latest5hLim!.ts) { latest5hLim = l5 }
            if let lw = fLimW, (latestWkLim == nil || lw.ts > latestWkLim!.ts) { latestWkLim = lw }
            allEntries.append(contentsOf: entries)
        }
        for k in claudeFileCache.keys where !seenPaths.contains(k) { claudeFileCache.removeValue(forKey: k) }

        // Real windows: the 5h limit is a block that starts at the hour of the first message after the previous block
        // ended; the weekly limit resets at a fixed weekly time (menu: weekly reset time), else a sliding 7 days.
        let sortedE = allEntries.sorted { $0.0 < $1.0 }
        var blockStart: Double? = nil
        for e in sortedE where blockStart == nil || e.0 >= blockStart! + 18000 { blockStart = (e.0 / 3600).rounded(.down) * 3600 }
        let block5: Double? = (blockStart != nil && now < blockStart! + 18000) ? blockStart : nil
        var effCut5: Double = block5 ?? Double.greatestFiniteMagnitude
        if let rst = latest5hLim?.resetAt, rst <= now { effCut5 = max(effCut5 == Double.greatestFiniteMagnitude ? rst : effCut5, rst) }
        var effCut7: Double = weekStart ?? cut7
        if let rst = latestWkLim?.resetAt, rst <= now { effCut7 = max(effCut7, rst) }

        for (ts, w, raw) in sortedE {
            if ts > newestOkTs { newestOkTs = ts }
            if ts >= effCut7 {
                w7 += w; turns7 += 1
                if oldest7 == nil || ts < oldest7! { oldest7 = ts }
            }
            if ts >= effCut5 {
                w5 += w; tok5 += raw; turns5 += 1
                if oldest5 == nil || ts < oldest5! { oldest5 = ts }
            }
        }

        let planRow = PLAN_BUDGETS.first { $0.0 == plan } ?? PLAN_BUDGETS[0]
        var pct5 = turns5 > 0 ? min(99.0, max(1.0, (w5 / planRow.2) * 100.0)) : 0.0
        var pct7 = turns7 > 0 ? min(99.0, max(1.0, (w7 / planRow.3) * 100.0)) : 0.0
        var r5: Double? = block5.map { $0 + 18000 } ?? oldest5.map { $0 + 18000 }
        var rw: Double? = {
            if let ws = weekStart { return ws + 7 * 86400 }
            if let rst = latestWkLim?.resetAt, rst <= now { return rst + 7 * 86400 }
            return oldest7.map { $0 + 7 * 86400 }
        }()
        var isEst = true
        var activeLimitKind: String? = nil

        // Lock to 100% (0% left) if a real rate_limit error happened AFTER the latest successful turn and hasn't reset yet
        if let lw = latestWkLim, lw.ts >= newestOkTs {
            let active = lw.resetAt.map { $0 > now } ?? (now - lw.ts < 21600)
            if active {
                activeLimitKind = "weekly"; isEst = false; pct7 = 100.0
                if let rst = lw.resetAt { rw = rst }
            }
        }
        if activeLimitKind == nil, let l5 = latest5hLim, l5.ts >= newestOkTs {
            let active = l5.resetAt.map { $0 > now } ?? (now - l5.ts < 7200)
            if active {
                activeLimitKind = "5h"; isEst = false; pct5 = 100.0
                if let rst = l5.resetAt { r5 = rst }
            }
        }

        return Usage(h5: pct5, r5: r5, wk: pct7, rw: rw, est: isEst, tokens: tok5 > 0 ? tok5 : nil, limitKind: activeLimitKind)
    }

    func skin(_ tool: String) -> String { (config["skins"] as? [String: String])?[tool] ?? DEFAULT_SKIN[tool] ?? "earth" }
    func color(_ tool: String) -> NSColor { SKINS.first { $0.0 == skin(tool) }?.2 ?? .systemBlue }
    func name(_ tool: String) -> String { NAMES[tool] ?? tool }
    func shortName(_ tool: String) -> String { SHORT_NAMES[tool] ?? tool }
    func label(_ a: Agent) -> String { a.title.isEmpty ? shortName(a.tool) : "\(shortName(a.tool)) · \(a.title)" }

    func push(force: Bool = false) {
        let asking = agents.filter { $0.state == "ask" }.map { shortName($0.tool) }
        let working = agents.filter { $0.state == "work" }.map { shortName($0.tool) }
        var tip = "🛰 Space Office"
        if agents.isEmpty {
            tip += "\n출근한 에이전트 없음 (우클릭 → 연결)"
        } else {
            if !asking.isEmpty { tip += "\n✋ 확인 필요: " + asking.joined(separator: ", ") }
            if !working.isEmpty { tip += "\n⌨ 일하는 중: " + working.joined(separator: ", ") }
            if asking.isEmpty && working.isEmpty { tip += "\n☕ 대기 중: " + agents.map { shortName($0.tool) }.joined(separator: ", ") }
        }
        for a in agents {
            if let u = usage[a.tool] {
                if u.limitKind == "weekly" || (u.wk ?? 0) >= 100 {
                    tip += "\n🚫 \(shortName(a.tool)) 주간 한도 도달 (0% 남음)"
                } else if u.limitKind == "5h" || (u.h5 ?? 0) >= 100 {
                    tip += "\n🚫 \(shortName(a.tool)) 5시간 한도 도달 (0% 남음)"
                } else if let h = u.h5 {
                    let rem = max(0, 100 - Int(h.rounded()))
                    tip += "\n🔋 \(shortName(a.tool)) 5시간 \(u.est ? "~" : "")\(rem)% 남음"
                }
            }
        }
        let vh = Int(voyageSec) / 3600, vm = (Int(voyageSec) % 3600) / 60
        tip += String(format: "\n🚀 오늘 항해 %02d:%02d", vh, vm)
        item.button?.toolTip = tip

        // Skip expensive WKWebView IPC only when BOTH popover and floating station are hidden!
        let needPop = force || pop.isShown
        let needFloat = (floatingPanel?.isVisible == true && floatingWeb != nil)
        guard needPop || needFloat else { return }

        var arr: [[String: Any]] = []
        for a in agents {
            let sessArr: [[String: Any]] = a.sessions.prefix(6).map { s in
                [
                    "id": s.id, "state": s.state, "t": s.t, "on": s.on,
                    "cwd": s.cwd, "project": s.project, "branch": s.branch, "title": s.title,
                    "entry": s.entry, "task": s.task, "ask": s.ask,
                    "lastTool": s.lastTool, "toolLog": s.toolLog
                ]
            }
            arr.append([
                "id": a.id, "tool": a.tool, "name": name(a.tool), "short": shortName(a.tool),
                "skin": skin(a.tool), "state": a.state, "t": a.t, "on": a.on,
                "workAt": a.workAt, "workSec": a.workSec, "doneCnt": a.doneCnt, "toolCnt": a.toolCnt,
                "cwd": a.cwd, "project": a.project, "title": a.title, "entry": a.entry,
                "task": a.task, "ask": a.ask, "lastTool": a.lastTool,
                "reply": latestReplies[a.tool] ?? "",
                "sessionCount": a.sessions.count, "sessions": sessArr
            ])
        }
        var us: [String: Any] = [:]
        for (k, u) in usage {
            var d: [String: Any] = [:]
            if let v = u.h5 { d["h5"] = v }
            if let v = u.r5 { d["r5"] = v }
            if let v = u.wk { d["wk"] = v }
            if let v = u.rw { d["rw"] = v }
            if u.est { d["est"] = true }
            if let tok = u.tokens { d["tokens"] = tok }
            if let lk = u.limitKind { d["limitKind"] = lk }
            if !d.isEmpty { us[k] = d }
        }
        var payload: [String: Any] = [
            "agents": arr, "usage": us, "connected": connectedCache,
            "lang": appLang(), "claudePlan": claudePlan(), "appVersion": appVersion,
            "seenVersion": (config["seenVersion"] as? String ?? ""),
            "floatingLayer": floatingLayer(), "floatingZoom": floatingZoom(),
            "floatingCollapsed": floatingCollapsed(), "floatingGhost": floatingGhost(),
            "muteSound": muteSound(), "missionLog": missionLog,
            "voyageSec": Int(voyageSec),
            "now": Date().timeIntervalSince1970
        ]
        if hasUpdate, let rel = latestRelease { payload["update"] = rel }
        guard let d = try? JSONSerialization.data(withJSONObject: payload), let s = String(data: d, encoding: .utf8) else { return }
        let js = "window.spaceUpdate&&window.spaceUpdate(\(s))"
        if needPop { web.evaluateJavaScript(js) }
        if needFloat { floatingWeb?.evaluateJavaScript(js) }
    }

    func focusTool(_ tool: String) {
        let appPaths: [String] = {
            switch tool {
            case "agy": return ["/Applications/Antigravity.app"]
            case "gemini": return ["/Applications/Gemini.app", "/System/Applications/Utilities/Terminal.app"]
            case "codex": return ["/Applications/Codex.app", "/Applications/ChatGPT.app", "/Applications/iTerm.app", "/System/Applications/Utilities/Terminal.app"]
            default: return ["/Applications/Claude.app", "/System/Applications/Utilities/Terminal.app"]
            }
        }()
        for p in appPaths where FM.fileExists(atPath: p) {
            NSWorkspace.shared.open(URL(fileURLWithPath: p))
            if pop.isShown { pop.performClose(nil) }
            break
        }
    }

    // Custom Liquid-Glass notification pill dropping directly beneath the ☀ menu bar icon!
    func dismissBanner(animated: Bool = true) {
        bannerTimer?.invalidate(); bannerTimer = nil
        guard let panel = bannerPanel else { return }
        if !animated { panel.orderOut(nil); bannerPanel = nil; return }
        var endFrame = panel.frame; endFrame.origin.y += 10
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.22
            panel.animator().alphaValue = 0
            panel.animator().setFrame(endFrame, display: true)
        }, completionHandler: { [weak self] in
            if self?.bannerPanel === panel {
                panel.orderOut(nil); self?.bannerPanel = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { self?.pumpBanners() }
            }
        })
    }

    @objc func bannerClicked() {
        let aid = bannerAgentId
        dismissBanner(animated: false)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.pumpBanners() }
        if !pop.isShown { click() }
        if let aid = aid, !aid.isEmpty {
            let escaped = aid.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "'", with: "\\'")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) { [weak self] in
                self?.web.evaluateJavaScript("window.selectAgent&&window.selectAgent('\(escaped)',true)")
            }
        }
    }

    @objc func bannerOpenClicked() {
        let tool = bannerTool
        dismissBanner(animated: false)
        if let tool = tool { focusTool(tool) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.pumpBanners() }
    }

    func toolBadgeEmoji(_ tool: String) -> String {
        switch tool {
        case "agy": return "🌍"
        case "gemini": return "🔱"
        case "codex": return "🔴"
        default: return "☀️"
        }
    }

    // Banner queue: several events at once (e.g. 3 sessions finishing together) used to overwrite each other.
    // Now they wait in line (urgent first), duplicates are dropped, and a long line of "done" banners is merged.
    struct PendingBanner { var title: String; var body: String; var tool: String?; var agentId: String?; var urgent: Bool }
    var bannerQueue: [PendingBanner] = []
    var bannerShownUrgent = false

    func notify(_ title: String, _ body: String, tool: String? = nil, agentId: String? = nil, urgent: Bool = false) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if self.bannerQueue.contains(where: { $0.title == title && $0.body == body }) { return }
            let item = PendingBanner(title: title, body: body, tool: tool, agentId: agentId, urgent: urgent)
            if urgent {
                let at = self.bannerQueue.firstIndex(where: { !$0.urgent }) ?? self.bannerQueue.count
                self.bannerQueue.insert(item, at: at)
                if self.bannerPanel != nil && !self.bannerShownUrgent { self.dismissBanner(animated: false) }
            } else {
                self.bannerQueue.append(item)
                if self.bannerQueue.count > 12 { self.bannerQueue.removeFirst(self.bannerQueue.count - 12) }
            }
            if self.bannerPanel == nil { self.pumpBanners() }
        }
    }

    func pumpBanners() {
        guard bannerPanel == nil, !bannerQueue.isEmpty else { return }
        let finished = bannerQueue.filter { !$0.urgent && $0.title.hasPrefix("✦") }
        if finished.count >= 3 {
            // Merge a pile of "finished" banners into one summary.
            let names = finished.prefix(3).map { $0.body.components(separatedBy: " · ").first ?? $0.body }
            bannerQueue.removeAll { !$0.urgent && $0.title.hasPrefix("✦") }
            let more = finished.count > 3 ? tr(" 외 \(finished.count - 3)건", " +\(finished.count - 3) more") : ""
            showBanner(tr("✦ 완료 \(finished.count)건", "✦ \(finished.count) tasks finished"), names.joined(separator: ", ") + more, tool: finished[0].tool, agentId: finished[0].agentId, urgent: false)
            return
        }
        let next = bannerQueue.removeFirst()
        let more = bannerQueue.count
        let body = more > 0 ? (next.body.isEmpty ? "" : next.body + "  ") + tr("(대기 \(more)건)", "(+\(more) waiting)") : next.body
        showBanner(next.title, body, tool: next.tool, agentId: next.agentId, urgent: next.urgent)
    }

    func showBanner(_ title: String, _ body: String, tool: String? = nil, agentId: String? = nil, urgent: Bool = false) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.dismissBanner(animated: false)
            self.bannerShownUrgent = urgent
            self.bannerTool = tool
            self.bannerAgentId = agentId

            let hasBtn = (tool != nil)
            let w: CGFloat = hasBtn ? 344 : 310
            let h: CGFloat = body.isEmpty ? 52 : 66
            let btnWin = self.item.button?.window
            let screenFrame = (btnWin?.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            let anchorX = btnWin?.frame.midX ?? (screenFrame.maxX - 180)
            let anchorTopY = btnWin?.frame.minY ?? screenFrame.maxY
            let x = min(max(screenFrame.minX + 12, anchorX - w / 2), screenFrame.maxX - w - 12)
            let targetY = anchorTopY - h - 7

            let startRect = NSRect(x: x, y: targetY + 12, width: w, height: h)
            let endRect = NSRect(x: x, y: targetY, width: w, height: h)

            let panel = NSPanel(contentRect: startRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .statusBar
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.ignoresMouseEvents = false
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.alphaValue = 0

            let fx = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: w, height: h))
            fx.material = .popover
            fx.blendingMode = .behindWindow
            fx.state = .active
            fx.wantsLayer = true
            fx.layer?.cornerRadius = 18
            fx.layer?.masksToBounds = true
            fx.layer?.borderWidth = 1
            fx.layer?.borderColor = (urgent ? NSColor(srgbRed: 1.0, green: 0.35, blue: 0.42, alpha: 0.55) : NSColor.white.withAlphaComponent(0.45)).cgColor

            let btnW: CGFloat = hasBtn ? 62 : 0
            let bodyClickW: CGFloat = hasBtn ? (w - btnW - 18) : w
            let bodyClickView = NSView(frame: NSRect(x: 0, y: 0, width: bodyClickW, height: h))
            let tap = NSClickGestureRecognizer(target: self, action: #selector(self.bannerClicked))
            bodyClickView.addGestureRecognizer(tap)
            fx.addSubview(bodyClickView)

            if let tool = tool {
                let badge = NSView(frame: NSRect(x: 12, y: (h - 38) / 2, width: 38, height: 38))
                badge.wantsLayer = true
                badge.layer?.cornerRadius = 10
                badge.layer?.backgroundColor = (urgent
                    ? NSColor(srgbRed: 0.96, green: 0.30, blue: 0.38, alpha: 0.16)
                    : NSColor(srgbRed: 0.48, green: 0.36, blue: 0.84, alpha: 0.16)).cgColor
                let emo = NSTextField(labelWithString: self.toolBadgeEmoji(tool))
                emo.font = NSFont.systemFont(ofSize: 20)
                emo.alignment = .center
                emo.frame = NSRect(x: 0, y: 6, width: 38, height: 26)
                badge.addSubview(emo)
                bodyClickView.addSubview(badge)
            } else {
                let iconView = NSImageView(frame: NSRect(x: 12, y: (h - 38) / 2, width: 38, height: 38))
                iconView.image = NSApp.applicationIconImage
                iconView.imageScaling = .scaleProportionallyUpOrDown
                iconView.wantsLayer = true
                iconView.layer?.cornerRadius = 9
                iconView.layer?.masksToBounds = true
                bodyClickView.addSubview(iconView)
            }

            let tx: CGFloat = 58
            let tw: CGFloat = bodyClickW - tx - 6
            let titleLbl = NSTextField(labelWithString: title)
            titleLbl.font = NSFont.systemFont(ofSize: 12.5, weight: .bold)
            titleLbl.textColor = NSColor.labelColor
            titleLbl.lineBreakMode = .byTruncatingTail
            titleLbl.frame = NSRect(x: tx, y: body.isEmpty ? (h - 18) / 2 : h - 27, width: tw, height: 18)
            bodyClickView.addSubview(titleLbl)

            if !body.isEmpty {
                let bodyLbl = NSTextField(wrappingLabelWithString: body)
                bodyLbl.font = NSFont.systemFont(ofSize: 11, weight: .regular)
                bodyLbl.textColor = NSColor.secondaryLabelColor
                bodyLbl.maximumNumberOfLines = 2
                bodyLbl.lineBreakMode = .byTruncatingTail
                bodyLbl.frame = NSRect(x: tx, y: 9, width: tw, height: 28)
                bodyClickView.addSubview(bodyLbl)
            }

            if hasBtn {
                let btnH: CGFloat = 28
                let openBtn = NSButton(frame: NSRect(x: w - btnW - 12, y: (h - btnH) / 2, width: btnW, height: btnH))
                openBtn.isBordered = false
                openBtn.wantsLayer = true
                openBtn.layer?.cornerRadius = 9
                openBtn.layer?.backgroundColor = (urgent
                    ? NSColor(srgbRed: 0.88, green: 0.19, blue: 0.29, alpha: 1.0)
                    : NSColor(srgbRed: 0.48, green: 0.36, blue: 0.84, alpha: 1.0)).cgColor
                let btnTitle = urgent ? self.tr("확인 ↗", "Check ↗") : self.tr("열기 ↗", "Open ↗")
                let pStyle = NSMutableParagraphStyle(); pStyle.alignment = .center
                openBtn.attributedTitle = NSAttributedString(
                    string: btnTitle,
                    attributes: [
                        .font: NSFont.systemFont(ofSize: 11, weight: .bold),
                        .foregroundColor: NSColor.white,
                        .paragraphStyle: pStyle
                    ]
                )
                openBtn.target = self
                openBtn.action = #selector(self.bannerOpenClicked)
                fx.addSubview(openBtn)
            }

            panel.contentView = fx
            panel.orderFrontRegardless()
            self.bannerPanel = panel
            if !self.muteSound() {
                let sName = urgent ? "Ping" : (title.contains("✦") ? "Glass" : "Pop")
                NSSound(named: NSSound.Name(sName))?.play()
            }

            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.24
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().alphaValue = 1
                panel.animator().setFrame(endRect, display: true)
            }

            let staySec: TimeInterval = urgent ? 6.8 : 4.8
            self.bannerTimer = Timer.scheduledTimer(withTimeInterval: staySec, repeats: false) { [weak self] _ in
                self?.dismissBanner(animated: true)
            }
        }
    }

    func appLang() -> String { (config["lang"] as? String) == "en" ? "en" : "ko" }
    func tr(_ ko: String, _ en: String) -> String { appLang() == "en" ? en : ko }

    func notifyChanges() {
        for a in agents {
            let p = prevState[a.id]
            if let p = p, p != a.state {
                if a.state == "ask" {
                    let detail = a.ask.isEmpty ? tr("승인 대기", "Waiting for approval") : a.ask
                    let body = a.project.isEmpty ? detail : "\(a.project) · \(detail)"
                    notify(tr("✋ \(label(a)) 확인 필요!", "✋ \(label(a)) needs input!"),
                           body, tool: a.tool, agentId: a.id, urgent: true)
                }
                if a.state == "done" {
                    doneGlowUntil = Date().timeIntervalSince1970 + 15
                    let reply = latestReplies[a.tool] ?? ""
                    let detail = !reply.isEmpty ? reply : (a.task.isEmpty ? tr("작업 완료", "Task completed") : a.task)
                    let body = a.project.isEmpty ? detail : "\(a.project) · \(detail)"
                    let br = a.sessions.first?.branch ?? ""
                    appendMissionLog(kind: "done", tool: a.tool, project: a.project, branch: br, summary: detail)
                    notify(tr("✦ \(label(a)) 완료!", "✦ \(label(a)) finished!"),
                           body, tool: a.tool, agentId: a.id, urgent: false)
                }
                if p == "off" && a.state != "off" {
                    notify(tr("🚪 \(name(a.tool)) 출근", "🚪 \(name(a.tool)) arrived"),
                           a.project.isEmpty ? tr("근무 시작", "Session started") : tr("\(a.project) 근무 시작", "Working in \(a.project)"),
                           tool: a.tool, agentId: a.id, urgent: false)
                }
            }
            prevState[a.id] = a.state
        }
        for (tool, u) in usage {
            guard let h = u.h5 else { continue }
            let aid = agents.first(where: { $0.tool == tool })?.id
            if let ph = prevH5[tool] {
                if ph < 70 && h >= 70 && h < 90 { notify("🟡 \(name(tool)) \(Int(h))%", tr("무거운 일은 조심! 몸이 커지는 중", "Approaching 5h limit"), tool: tool, agentId: aid) }
                if ph < 90 && h >= 90 { notify(tr("🔋 \(name(tool)) \(Int(h))% · 회복하러 갔어요", "🔋 \(name(tool)) \(Int(h))% · Recharging"), tr("리셋되면 다시 출근해요", "Will return after reset"), tool: tool, agentId: aid) }
                if ph >= 90 && h < 50 { notify(tr("🌅 \(name(tool)) 회복! 출근!", "🌅 \(name(tool)) recharged!"), tr("사용량이 리셋됐어요", "Usage limit reset"), tool: tool, agentId: aid) }
            }
            prevH5[tool] = h
        }
    }

    // MARK: menu-bar icon — crisp Sun Captain mascot + supernova bright glow on task completion!
    func drawIcon() {
        let t = Date().timeIntervalSince1970
        let blink = Int(t * 4) % 2 == 0
        let hasAsk = agents.contains { $0.state == "ask" }
        let hasWork = agents.contains { $0.state == "work" }
        let isDoneGlow = t < doneGlowUntil
        if !hasAsk && !hasWork && !isDoneGlow {
            let staticKey = agents.map { "\($0.id):\($0.state):\(skin($0.tool))" }.joined(separator: "|")
            if staticKey == lastIconStaticKey && item.button?.image != nil { return }
            lastIconStaticKey = staticKey
        } else {
            lastIconStaticKey = ""
        }
        let pulse = CGFloat(0.5 + 0.5 * sin(t * 8.0))
        let img = NSImage(size: NSSize(width: 30, height: 18), flipped: false) { _ in
            let cx: CGFloat = 15
            let bob: CGFloat = isDoneGlow ? CGFloat(abs(sin(t * 9.0))) * 1.4 : (hasWork ? (blink ? 0.6 : -0.4) : 0)
            let cy: CGFloat = 8.4 + bob

            // 0. SUPERNOVA BRIGHT GLOW when a task finishes!
            if isDoneGlow {
                let haloR: CGFloat = 8.5 + pulse * 2.4
                let haloRect = NSRect(x: cx - haloR, y: cy - haloR, width: haloR * 2, height: haloR * 2)
                if let grad = NSGradient(colors: [
                    NSColor(srgbRed: 1.0, green: 1.0, blue: 0.94, alpha: 0.95),
                    NSColor(srgbRed: 1.0, green: 0.91, blue: 0.36, alpha: 0.65 + pulse * 0.25),
                    NSColor(srgbRed: 1.0, green: 0.84, blue: 0.20, alpha: 0.0)
                ]) {
                    grad.draw(in: NSBezierPath(ovalIn: haloRect), relativeCenterPosition: .zero)
                }
                // Spinning radiant starburst rays
                NSColor(srgbRed: 1.0, green: 0.99, blue: 0.85, alpha: 0.95).setStroke()
                for k in 0..<8 {
                    let a = Double(k) * .pi / 4.0 + t * 1.6
                    let p = NSBezierPath()
                    p.move(to: NSPoint(x: cx + CGFloat(cos(a)) * 6.0, y: cy + CGFloat(sin(a)) * 6.0))
                    p.line(to: NSPoint(x: cx + CGFloat(cos(a)) * (8.2 + pulse * 1.6), y: cy + CGFloat(sin(a)) * (8.2 + pulse * 1.6)))
                    p.lineWidth = 1.25; p.lineCapStyle = .round; p.stroke()
                }
            }

            // 1. Tilted orbit ring (high contrast white/gold with subtle dark shadow)
            let ring = NSBezierPath()
            ring.appendOval(in: NSRect(x: cx - 11.5, y: cy - 3.6, width: 23, height: 7.2))
            var xform = AffineTransform(translationByX: cx, byY: cy)
            xform.rotate(byDegrees: -14)
            xform.translate(x: -cx, y: -cy)
            ring.transform(using: xform)
            NSColor(srgbRed: 0.12, green: 0.10, blue: 0.24, alpha: 0.35).setStroke()
            ring.lineWidth = 2.4; ring.stroke()
            (hasAsk && blink
                ? NSColor(srgbRed: 1.0, green: 0.42, blue: 0.46, alpha: 0.98)
                : isDoneGlow
                    ? NSColor(srgbRed: 1.0, green: 1.0, blue: 0.92, alpha: 1.0)
                    : NSColor(srgbRed: 1.0, green: 0.96, blue: 0.84, alpha: 0.92)).setStroke()
            ring.lineWidth = isDoneGlow ? 1.55 : 1.25; ring.stroke()

            // 2. Golden Sun rays when working (and not already in supernova glow)
            if hasWork && !isDoneGlow {
                let rayCol = blink
                    ? NSColor(srgbRed: 1.0, green: 0.90, blue: 0.42, alpha: 0.95)
                    : NSColor(srgbRed: 1.0, green: 0.76, blue: 0.28, alpha: 0.75)
                rayCol.setFill()
                for k in 0..<8 {
                    let a = Double(k) * .pi / 4.0 + (blink ? 0.2 : 0)
                    let rx = cx + CGFloat(cos(a)) * 6.8
                    let ry = cy + CGFloat(sin(a)) * 6.8
                    NSRect(x: rx - 0.7, y: ry - 0.7, width: 1.4, height: 1.4).fill()
                }
            }

            // 3. Cute Sun Captain body (extra radiant when done!)
            let r: CGFloat = 5.3
            let bodyRect = NSRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)
            (isDoneGlow
                ? NSColor(srgbRed: 1.0, green: 0.98, blue: 0.82, alpha: 1)
                : NSColor(srgbRed: 0.84, green: 0.44, blue: 0.08, alpha: 1)).setFill()
            NSBezierPath(ovalIn: bodyRect.insetBy(dx: -0.8, dy: -0.8)).fill()
            (isDoneGlow
                ? NSColor(srgbRed: 1.0, green: 0.93, blue: 0.52, alpha: 1)
                : NSColor(srgbRed: 1.0, green: 0.82, blue: 0.32, alpha: 1)).setFill()
            NSBezierPath(ovalIn: bodyRect).fill()
            NSColor(srgbRed: 1.0, green: 0.98, blue: 0.84, alpha: isDoneGlow ? 1.0 : 0.9).setFill()
            NSBezierPath(ovalIn: NSRect(x: cx - 3.3, y: cy - 3.0, width: 6.6, height: 6.0)).fill()

            // 4. Tiny Captain Hat
            NSColor(srgbRed: 0.16, green: 0.23, blue: 0.46, alpha: 1).setFill()
            NSBezierPath(roundedRect: NSRect(x: cx - 4.2, y: cy + 3.8, width: 8.4, height: 3.6), xRadius: 1.0, yRadius: 1.0).fill()
            NSColor.white.setFill()
            NSRect(x: cx - 4.8, y: cy + 3.4, width: 9.6, height: 1.0).fill()
            NSColor(srgbRed: 1.0, green: 0.84, blue: 0.28, alpha: 1).setFill()
            NSRect(x: cx - 0.8, y: cy + 5.0, width: 1.6, height: 1.4).fill()

            // 5. Cute pixel face (happy smiling eyes when done!)
            NSColor(srgbRed: 0.15, green: 0.12, blue: 0.30, alpha: 1).setFill()
            if isDoneGlow {
                // Happy ^ ^ eyes
                NSRect(x: cx - 2.6, y: cy + 0.5, width: 1.8, height: 1.0).fill()
                NSRect(x: cx + 0.8, y: cy + 0.5, width: 1.8, height: 1.0).fill()
                NSRect(x: cx - 1.2, y: cy - 1.6, width: 2.4, height: 1.1).fill()
            } else {
                NSRect(x: cx - 2.3, y: cy + 0.1, width: 1.3, height: 1.5).fill()
                NSRect(x: cx + 1.0, y: cy + 0.1, width: 1.3, height: 1.5).fill()
                NSRect(x: cx - 1.0, y: cy - 1.7, width: 2.0, height: 0.9).fill()
            }
            NSColor(srgbRed: 1.0, green: 0.56, blue: 0.66, alpha: 0.95).setFill()
            NSRect(x: cx - 3.4, y: cy - 0.8, width: 1.1, height: 0.9).fill()
            NSRect(x: cx + 2.3, y: cy - 0.8, width: 1.1, height: 0.9).fill()

            // 6. Orbiting companion dots
            for (i, a) in self.agents.prefix(4).enumerated() {
                if a.state == "off" { continue }
                let working = a.state == "work"
                var ang = self.angles[a.id] ?? (Double(i) * 1.8 + 0.4)
                if working || isDoneGlow { ang += 0.18; self.angles[a.id] = ang }
                if !working && a.tool == "claude" { continue }
                let ox = CGFloat(cos(ang)) * 11.2
                let oy = CGFloat(sin(ang)) * 3.5
                let rot: CGFloat = -14 * .pi / 180
                let px = cx + ox * cos(rot) - oy * sin(rot)
                let py = cy + ox * sin(rot) + oy * cos(rot)
                let dr: CGFloat = working ? 2.5 : 2.0
                NSColor.white.setFill()
                NSBezierPath(ovalIn: NSRect(x: px - dr - 0.6, y: py - dr - 0.6, width: (dr + 0.6) * 2, height: (dr + 0.6) * 2)).fill()
                self.color(a.tool).setFill()
                NSBezierPath(ovalIn: NSRect(x: px - dr, y: py - dr, width: dr * 2, height: dr * 2)).fill()
            }

            // 7. Alert badge (red pulse for "ask") or BIG Dual Sparkles (for "done")
            if hasAsk {
                let br: CGFloat = blink ? 3.2 : 2.6
                NSColor.white.setFill()
                NSBezierPath(ovalIn: NSRect(x: 25.0 - br - 0.7, y: 13.5 - br - 0.7, width: (br + 0.7) * 2, height: (br + 0.7) * 2)).fill()
                NSColor(srgbRed: 0.96, green: 0.24, blue: 0.30, alpha: 1).setFill()
                NSBezierPath(ovalIn: NSRect(x: 25.0 - br, y: 13.5 - br, width: br * 2, height: br * 2)).fill()
            } else if isDoneGlow {
                let drawStar: (CGFloat, CGFloat, CGFloat) -> Void = { sx, sy, s in
                    NSColor.white.setFill()
                    NSRect(x: sx - 0.6, y: sy - s, width: 1.2, height: s * 2).fill()
                    NSRect(x: sx - s, y: sy - 0.6, width: s * 2, height: 1.2).fill()
                }
                drawStar(25.2, 13.6, blink ? 3.2 : 2.0)
                drawStar(4.6, 13.4, blink ? 2.0 : 3.0)
            }
            return true
        }
        img.isTemplate = false
        item.button?.image = img
    }

    // MARK: Borderless Transparent Floating Space Station (Spaceship Toggle + Free Zoom + Ghost Mode + Global Hotkey)
    func floatingEnabled() -> Bool { (config["floatingEnabled"] as? Bool) ?? true }
    func floatingLayer() -> String { (config["floatingLayer"] as? String) == "desktop" ? "desktop" : "pip" }
    func floatingCollapsed() -> Bool { (config["floatingCollapsed"] as? Bool) ?? false }
    func floatingGhost() -> Bool { (config["floatingGhost"] as? Bool) ?? false }
    func muteSound() -> Bool { (config["muteSound"] as? Bool) ?? false }
    func floatingZoom() -> Double {
        if let z = num(config["floatingZoom"]) { return max(0.55, min(1.50, z)) }
        let legacy = config["floatingScale"] as? String ?? "m"
        return legacy == "s" ? 0.78 : (legacy == "l" ? 1.25 : 1.0)
    }
    func currentFloatingSize() -> NSSize {
        if floatingCollapsed() { return NSSize(width: 118, height: 118) }
        let z = CGFloat(floatingZoom())
        return NSSize(width: max(310, round(520 * z)), height: max(215, round(340 * z)))
    }

    func gitBranch(for cwd: String) -> String {
        guard !cwd.isEmpty else { return "" }
        let now = Date().timeIntervalSince1970
        if let cached = gitBranchCache[cwd], now - cached.1 < 15 { return cached.0 }
        var dir = URL(fileURLWithPath: cwd)
        var found = ""
        for _ in 0..<4 {
            let dotGit = dir.appendingPathComponent(".git")
            var isDir: ObjCBool = false
            if FM.fileExists(atPath: dotGit.path, isDirectory: &isDir) {
                var headURL = dotGit.appendingPathComponent("HEAD")
                if !isDir.boolValue, let ptr = try? String(contentsOf: dotGit, encoding: .utf8),
                   ptr.hasPrefix("gitdir:") {
                    let rel = ptr.dropFirst(7).trimmingCharacters(in: .whitespacesAndNewlines)
                    let base = rel.hasPrefix("/") ? URL(fileURLWithPath: rel) : dir.appendingPathComponent(rel)
                    headURL = base.appendingPathComponent("HEAD")
                }
                if let head = try? String(contentsOf: headURL, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines) {
                    if head.hasPrefix("ref: refs/heads/") { found = String(head.dropFirst(16)) }
                    else if head.count >= 7 { found = String(head.prefix(7)) }
                }
                break
            }
            let parent = dir.deletingLastPathComponent()
            if parent.path == dir.path { break }
            dir = parent
        }
        gitBranchCache[cwd] = (found, now)
        return found
    }

    func registerGlobalHotKey() {
        globalHotKeyDelegate = self
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ -> OSStatus in
            DispatchQueue.main.async { globalHotKeyDelegate?.togglePopoverHotKey() }
            return noErr
        }, 1, &eventType, nil, nil)
        let hotKeyID = EventHotKeyID(signature: OSType(0x53504F46), id: 1) // 'SPOF'
        // Option + Shift + Space (keyCode 49) -> opens Mission Control anywhere without Accessibility prompt!
        RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey | shiftKey), hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    func togglePopoverHotKey() {
        if pop.isShown {
            pop.performClose(nil)
        } else {
            openPopoverMenu()
        }
    }

    func setupFloatingPanel() {
        if let fp = floatingPanel {
            fp.orderFront(nil)
            applyFloatingLayer()
            applyFloatingGhost()
            floatingWeb?.evaluateJavaScript("window.spaceVisible&&window.spaceVisible(true)")
            push(force: true)
            return
        }
        let sz = currentFloatingSize()
        let vis = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let savedX = num(config["floatingX"]).map { CGFloat($0) }
        let savedY = num(config["floatingY"]).map { CGFloat($0) }
        let ox = savedX ?? (vis.maxX - sz.width - 24)
        let oy = savedY ?? (vis.minY + 28)
        let rect = NSRect(x: max(vis.minX - 60, min(vis.maxX - 80, ox)),
                          y: max(vis.minY - 40, min(vis.maxY - 80, oy)),
                          width: sz.width, height: sz.height)

        let panel = NSPanel(
            contentRect: rect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = false

        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(self, name: "spaceAction")
        let fw = FloatingWebView(frame: NSRect(origin: .zero, size: sz), configuration: cfg)
        fw.autoresizingMask = [.width, .height]
        fw.setValue(false, forKey: "drawsBackground")
        if #available(macOS 12.0, *) { fw.underPageBackgroundColor = .clear }
        fw.wantsLayer = true
        fw.layer?.isOpaque = false
        fw.layer?.backgroundColor = NSColor.clear.cgColor
        if let base = Bundle.main.url(forResource: "office", withExtension: "html"),
           var comps = URLComponents(url: base, resolvingAgainstBaseURL: false) {
            comps.queryItems = [URLQueryItem(name: "mode", value: "floating")]
            if let fu = comps.url {
                fw.loadFileURL(fu, allowingReadAccessTo: base.deletingLastPathComponent())
            }
        }
        panel.contentView = fw
        floatingPanel = panel
        floatingWeb = fw
        NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            if let o = self?.floatingPanel?.frame.origin { self?.scheduleSaveFloatingPos(o) }
        }
        applyFloatingLayer()
        applyFloatingGhost()
        panel.orderFront(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) { [weak self] in
            self?.floatingWeb?.evaluateJavaScript("window.spaceVisible&&window.spaceVisible(true)")
            self?.push(force: true)
        }
    }

    func applyFloatingGhost() {
        guard let panel = floatingPanel else { return }
        let ghost = floatingGhost() && !floatingCollapsed()
        panel.ignoresMouseEvents = ghost
        panel.alphaValue = ghost ? 0.78 : 1.0
    }

    func applyFloatingLayer() {
        guard let panel = floatingPanel else { return }
        if floatingLayer() == "pip" {
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.orderFront(nil)
        } else {
            let desktopLvl = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
            panel.level = desktopLvl
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            panel.orderFront(nil)
        }
    }

    func applyFloatingFrame(animated: Bool) {
        guard let panel = floatingPanel else { return }
        let newSz = currentFloatingSize()
        let oldF = panel.frame
        // Anchor to bottom-right corner so collapsing into the 🛸 spaceship stays pinned cleanly in the corner!
        let newOrigin = NSPoint(x: oldF.maxX - newSz.width, y: oldF.minY)
        panel.setFrame(NSRect(origin: newOrigin, size: newSz), display: true, animate: animated)
        applyFloatingGhost()
        scheduleSaveFloatingPos(newOrigin)
    }

    func hideFloatingPanel() {
        floatingWeb?.evaluateJavaScript("window.spaceVisible&&window.spaceVisible(false)")
        floatingPanel?.orderOut(nil)
    }

    func scheduleSaveFloatingPos(_ origin: NSPoint) {
        floatSaveTimer?.invalidate()
        floatSaveTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.config["floatingX"] = Double(origin.x)
            self.config["floatingY"] = Double(origin.y)
            self.saveConfig()
        }
    }
    func scheduleSaveFloatingState() {
        floatSaveTimer?.invalidate()
        floatSaveTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            if let o = self.floatingPanel?.frame.origin {
                self.config["floatingX"] = Double(o.x)
                self.config["floatingY"] = Double(o.y)
            }
            self.saveConfig()
        }
    }

    func openPopoverMenu(selectAgentId: String? = nil) {
        guard let b = item.button else { return }
        if !pop.isShown {
            pop.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
        }
        NSApp.activate(ignoringOtherApps: true)
        web.window?.makeKeyAndOrderFront(nil)
        web.window?.makeFirstResponder(web)
        web.evaluateJavaScript("window.spaceVisible&&window.spaceVisible(true)")
        push(force: true)
        if let aid = selectAgentId, !aid.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
                self?.web.evaluateJavaScript("window.selectAgent&&window.selectAgent('\(aid)',true)")
            }
        }
    }

    @objc func toggleFloatingMenu() {
        let next = !floatingEnabled()
        config["floatingEnabled"] = next
        saveConfig()
        if next { setupFloatingPanel() } else { hideFloatingPanel() }
    }
    @objc func toggleFloatingLayerMenu() {
        let next = floatingLayer() == "pip" ? "desktop" : "pip"
        config["floatingLayer"] = next
        if !floatingEnabled() { config["floatingEnabled"] = true; setupFloatingPanel() }
        saveConfig()
        applyFloatingLayer()
        push(force: true)
    }
    @objc func toggleFloatingGhostMenu() {
        config["floatingGhost"] = !floatingGhost()
        saveConfig()
        applyFloatingGhost()
        push(force: true)
    }
    @objc func toggleMuteMenu() {
        config["muteSound"] = !muteSound()
        saveConfig()
        push(force: true)
    }
    @objc func setFloatingScaleMenu(_ s: NSMenuItem) {
        guard let z = s.representedObject as? Double else { return }
        config["floatingZoom"] = z
        config["floatingCollapsed"] = false
        if !floatingEnabled() { config["floatingEnabled"] = true; setupFloatingPanel() }
        saveConfig()
        applyFloatingFrame(animated: true)
        push(force: true)
    }

    /// Cleanly trim a local assistant reply into a concise 1-line briefing for the 3D LED board (0 tokens).
    func cleanReplyLine(_ raw: String) -> String {
        let stripped = raw
            .replacingOccurrences(of: "```[\\s\\S]*?```", with: "", options: .regularExpression)
            .replacingOccurrences(of: "\\[([^\\]]+)\\]\\([^\\)]+\\)", with: "$1", options: .regularExpression)
        for part in stripped.components(separatedBy: .newlines) {
            var line = part.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            while line.hasPrefix("#") || line.hasPrefix("-") || line.hasPrefix("*") || line.hasPrefix(">") || line.hasPrefix(" ") {
                line.removeFirst()
            }
            line = line.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if line.count >= 4 {
                return line.count > 44 ? String(line.prefix(43)) + "…" : line
            }
        }
        return ""
    }

    func tailString(of url: URL, maxBytes: UInt64 = 65536) -> String? {
        guard let fh = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? fh.close() }
        let end = fh.seekToEndOfFile()
        let start = end > maxBytes ? end - maxBytes : 0
        fh.seek(toFileOffset: start)
        return String(data: fh.readDataToEndOfFile(), encoding: .utf8)
    }

    func newestFile(in root: URL, ext: String, matching: ((URL) -> Bool)? = nil) -> URL? {
        guard let en = FM.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles]) else { return nil }
        var best: (URL, Double)? = nil
        for case let f as URL in en where f.pathExtension == ext {
            if let m = matching, !m(f) { continue }
            let mt = (try? f.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate?.timeIntervalSince1970 ?? 0
            if best == nil || mt > best!.1 { best = (f, mt) }
        }
        return best?.0
    }

    func scanLatestReplies(now: Double) -> [String: String] {
        var out: [String: String] = [:]
        // 1. Claude: newest JSONL tail -> last assistant text block
        if let cf = newestFile(in: HOME.appendingPathComponent(".claude/projects"), ext: "jsonl"),
           let txt = tailString(of: cf) {
            for line in txt.split(separator: "\n").reversed() {
                guard line.contains("\"type\":\"assistant\""), line.contains("\"type\":\"text\""),
                      !line.contains("\"isApiErrorMessage\":true"),
                      let d = String(line).data(using: .utf8),
                      let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                      let msg = obj["message"] as? [String: Any],
                      let arr = msg["content"] as? [[String: Any]] else { continue }
                for blk in arr {
                    if (blk["type"] as? String) == "text", let t = blk["text"] as? String {
                        let c = cleanReplyLine(t)
                        if !c.isEmpty { out["claude"] = c; break }
                    }
                }
                if out["claude"] != nil { break }
            }
        }
        // 2. Antigravity: newest brain transcript -> last PLANNER_RESPONSE content
        let agyRoot = HOME.appendingPathComponent(".gemini/antigravity/brain")
        if let dirs = try? FM.contentsOfDirectory(at: agyRoot, includingPropertiesForKeys: nil) {
            var bestA: (URL, Double)? = nil
            for d in dirs {
                let tf = d.appendingPathComponent(".system_generated/logs/transcript.jsonl")
                let mt = (try? tf.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate?.timeIntervalSince1970 ?? 0
                if mt > 0 && (bestA == nil || mt > bestA!.1) { bestA = (tf, mt) }
            }
            if let af = bestA?.0, let txt = tailString(of: af) {
                for line in txt.split(separator: "\n").reversed() {
                    guard line.contains("\"PLANNER_RESPONSE\""),
                          let d = String(line).data(using: .utf8),
                          let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                          let content = obj["content"] as? String, !content.isEmpty else { continue }
                    let c = cleanReplyLine(content)
                    if !c.isEmpty { out["agy"] = c; break }
                }
            }
        }
        // 3. Codex: newest session JSONL -> last assistant message text
        if let xf = newestFile(in: HOME.appendingPathComponent(".codex/sessions"), ext: "jsonl"),
           let txt = tailString(of: xf) {
            for line in txt.split(separator: "\n").reversed() {
                guard line.contains("\"agent_message\"") || line.contains("\"assistant\""),
                      let d = String(line).data(using: .utf8),
                      let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { continue }
                if let p = obj["payload"] as? [String: Any] {
                    if let msg = p["message"] as? String {
                        let c = cleanReplyLine(msg)
                        if !c.isEmpty { out["codex"] = c; break }
                    }
                    if let arr = p["content"] as? [[String: Any]] {
                        for blk in arr {
                            if let t = blk["text"] as? String {
                                let c = cleanReplyLine(t)
                                if !c.isEmpty { out["codex"] = c; break }
                            }
                        }
                    }
                }
                if out["codex"] != nil { break }
            }
        }
        return out
    }

    // MARK: menu
    @objc func click() {
        dismissBanner(animated: false)
        doneGlowUntil = 0
        lastIconStaticKey = ""
        drawIcon()
        if NSApp.currentEvent?.type == .rightMouseUp { showMenu(); return }
        if pop.isShown { pop.performClose(nil) }
        else if let b = item.button {
            pop.show(relativeTo: b.bounds, of: b, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
            web.window?.makeKeyAndOrderFront(nil)
            web.window?.makeFirstResponder(web)
            web.evaluateJavaScript("window.spaceVisible&&window.spaceVisible(true)")
            triggerUsageScan(now: Date().timeIntervalSince1970, needClaude: true, needAgy: true)
            push(force: true)
        }
    }

    func showMenu() {
        let m = NSMenu()
        if hasUpdate, let rel = latestRelease, let rv = rel["version"] as? String {
            m.addItem(withTitle: tr("✨ 새 버전 v\(rv) 자동 업데이트…", "✨ Update to v\(rv) now…"),
                      action: #selector(triggerUpdateMenu), keyEquivalent: "").target = self
            m.addItem(.separator())
        }
        let fl = NSMenuItem(title: tr("🛰 바탕화면 우주 사무실", "🛰 Floating Desktop Station"), action: #selector(toggleFloatingMenu), keyEquivalent: "")
        fl.target = self; fl.state = floatingEnabled() ? .on : .off
        m.addItem(fl)
        let pip = NSMenuItem(title: tr("📌 항상 위 (PiP) 모드", "📌 Always on Top (PiP)"), action: #selector(toggleFloatingLayerMenu), keyEquivalent: "")
        pip.target = self; pip.state = (floatingEnabled() && floatingLayer() == "pip") ? .on : .off
        m.addItem(pip)
        let gh = NSMenuItem(title: tr("👻 클릭 통과 (고스트 모드)", "👻 Click-through (Ghost Mode)"), action: #selector(toggleFloatingGhostMenu), keyEquivalent: "")
        gh.target = self; gh.state = floatingGhost() ? .on : .off
        m.addItem(gh)
        let mt = NSMenuItem(title: tr("🔇 알림 소리 끄기", "🔇 Mute Alert Sounds"), action: #selector(toggleMuteMenu), keyEquivalent: "")
        mt.target = self; mt.state = muteSound() ? .on : .off
        m.addItem(mt)
        let fsz = NSMenuItem(title: tr("📐 플로팅 크기", "📐 Floating Size"), action: nil, keyEquivalent: ""); let fszm = NSMenu()
        for (z, title) in [(0.72, "70%"), (1.0, "100%"), (1.3, "130%"), (1.6, "160%")] {
            let it = NSMenuItem(title: title, action: #selector(setFloatingScaleMenu(_:)), keyEquivalent: "")
            it.target = self; it.representedObject = z
            it.state = abs(floatingZoom() - z) < 0.12 ? .on : .off
            fszm.addItem(it)
        }
        fsz.submenu = fszm; m.addItem(fsz)
        m.addItem(.separator())

        let cc = claudeConnected()
        m.addItem(withTitle: cc ? tr("✓ Claude Code 연결됨 — 연결 끊기", "✓ Claude Code Connected — Disconnect") : tr("Claude Code 연결…", "Connect Claude Code…"),
                  action: cc ? #selector(disconnectClaude) : #selector(connectClaude), keyEquivalent: "").target = self
        let ac = agyConnected()
        m.addItem(withTitle: ac ? tr("✓ Antigravity 연결됨 — 연결 끊기", "✓ Antigravity Connected — Disconnect") : tr("Antigravity 연결…", "Connect Antigravity…"),
                  action: ac ? #selector(disconnectAgy) : #selector(connectAgy), keyEquivalent: "").target = self
        let gc = geminiConnected()
        m.addItem(withTitle: gc ? tr("✓ Gemini 연결됨 — 연결 끊기", "✓ Gemini Connected — Disconnect") : tr("Gemini 연결…", "Connect Gemini…"),
                  action: gc ? #selector(disconnectGemini) : #selector(connectGemini), keyEquivalent: "").target = self
        let xc = codexConnected()
        m.addItem(withTitle: xc ? tr("✓ Codex / GPT 연결됨 — 연결 끊기", "✓ Codex / GPT Connected — Disconnect") : tr("Codex / GPT 연결…", "Connect Codex / GPT…"),
                  action: xc ? #selector(disconnectCodex) : #selector(connectCodex), keyEquivalent: "").target = self
        m.addItem(.separator())

        let sk = NSMenuItem(title: tr("🪐 행성 모습", "🪐 Planet Skin"), action: nil, keyEquivalent: ""); let sm = NSMenu()
        for tool in TOOL_ORDER {
            let ai = NSMenuItem(title: name(tool), action: nil, keyEquivalent: ""); let am = NSMenu()
            for s in SKINS {
                let it = NSMenuItem(title: s.1, action: #selector(setSkin(_:)), keyEquivalent: "")
                it.target = self; it.representedObject = [tool, s.0]
                it.state = skin(tool) == s.0 ? .on : .off
                am.addItem(it)
            }
            ai.submenu = am; sm.addItem(ai)
        }
        sk.submenu = sm; m.addItem(sk)

        let pl = NSMenuItem(title: tr("📊 Claude 플랜 기준", "📊 Claude Plan Budget"), action: nil, keyEquivalent: ""); let pm = NSMenu()
        for (k, title, _, _) in PLAN_BUDGETS {
            let it = NSMenuItem(title: title, action: #selector(setPlan(_:)), keyEquivalent: "")
            it.target = self; it.representedObject = k
            it.state = claudePlan() == k ? .on : .off
            pm.addItem(it)
        }
        pl.submenu = pm; m.addItem(pl)
        let wr = NSMenuItem(title: tr("🗓 주간 리셋 시각…", "🗓 Weekly reset time…"), action: #selector(setWeeklyReset), keyEquivalent: ""); wr.target = self
        m.addItem(wr)
        let ag = NSMenuItem(title: tr("🌍 Antigravity 사용량 맞추기…", "🌍 Sync Antigravity usage…"), action: #selector(syncAgyUsage), keyEquivalent: ""); ag.target = self
        m.addItem(ag)

        let lg = NSMenuItem(title: "🌐 언어 / Language", action: nil, keyEquivalent: ""); let lm = NSMenu()
        for (k, title) in [("ko", "한국어"), ("en", "English")] {
            let it = NSMenuItem(title: title, action: #selector(setLang(_:)), keyEquivalent: "")
            it.target = self; it.representedObject = k
            it.state = appLang() == k ? .on : .off
            lm.addItem(it)
        }
        lg.submenu = lm; m.addItem(lg)

        let li = NSMenuItem(title: tr("로그인할 때 열기", "Launch at Login"), action: #selector(toggleLogin), keyEquivalent: ""); li.target = self
        if #available(macOS 13.0, *) { li.state = SMAppService.mainApp.status == .enabled ? .on : .off }
        m.addItem(li)
        if agents.contains(where: { $0.state == "off" }) {
            m.addItem(withTitle: tr("퇴근한 자리 비우기", "Clear Offline Seats"), action: #selector(clearOffline), keyEquivalent: "").target = self
        }
        m.addItem(withTitle: tr("🔄 업데이트 확인… (v\(appVersion))", "🔄 Check for Updates… (v\(appVersion))"), action: #selector(checkUpdateManual), keyEquivalent: "").target = self
        m.addItem(withTitle: tr("데이터 폴더 열기", "Open Data Folder"), action: #selector(openData), keyEquivalent: "").target = self
        m.addItem(.separator())
        m.addItem(withTitle: tr("Space Office 끄기", "Quit Space Office"), action: #selector(quit), keyEquivalent: "q").target = self
        item.menu = m; item.button?.performClick(nil); item.menu = nil
    }

    // MARK: Auto-Update Checker & 1-Click Updater
    func isNewerVersion(_ remote: String, than current: String) -> Bool {
        let r = remote.split(separator: ".").compactMap { Int($0) }
        let c = current.split(separator: ".").compactMap { Int($0) }
        for i in 0..<max(r.count, c.count) {
            let rv = i < r.count ? r[i] : 0
            let cv = i < c.count ? c[i] : 0
            if rv != cv { return rv > cv }
        }
        return false
    }

    @objc func checkUpdateManual() { checkForUpdates(manual: true) }
    @objc func triggerUpdateMenu() { performUpdate() }

    func checkForUpdates(manual: Bool) {
        let urls = [
            "https://sunnyim228.github.io/space-office/version.json?t=\(Int(Date().timeIntervalSince1970))",
            "https://raw.githubusercontent.com/sunnyim228/space-office/main/version.json"
        ]
        fetchVersionJSON(urls: urls, idx: 0, manual: manual)
    }

    func fetchVersionJSON(urls: [String], idx: Int, manual: Bool) {
        guard idx < urls.count, let u = URL(string: urls[idx]) else {
            if manual {
                notify(tr("업데이트 확인 실패", "Update check failed"), tr("네트워크 연결을 확인해 주세요", "Check your internet connection"))
            }
            return
        }
        var req = URLRequest(url: u)
        req.timeoutInterval = 8
        req.cachePolicy = .reloadIgnoringLocalCacheData
        URLSession.shared.dataTask(with: req) { [weak self] data, resp, _ in
            guard let self = self else { return }
            let ok = (resp as? HTTPURLResponse)?.statusCode == 200
            if ok, let d = data,
               let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
               let rv = obj["version"] as? String {
                DispatchQueue.main.async {
                    self.latestRelease = obj
                    let newer = self.isNewerVersion(rv, than: self.appVersion)
                    self.hasUpdate = newer
                    self.push(force: true)
                    if newer {
                        let title = (self.appLang() == "en" ? obj["title_en"] : obj["title_ko"]) as? String ?? "v\(rv)"
                        self.notify(self.tr("✨ 새 버전 v\(rv) 출시!", "✨ Space Office v\(rv) available!"), title)
                    } else if manual {
                        self.notify(self.tr("✓ 최신 버전입니다 (v\(self.appVersion))", "✓ You're up to date (v\(self.appVersion))"),
                                    self.tr("이미 가장 최신 우주 정거장을 쓰고 있어요", "Running the latest Space Office"))
                    }
                }
            } else {
                self.fetchVersionJSON(urls: urls, idx: idx + 1, manual: manual)
            }
        }.resume()
    }

    func findRepoRoot() -> URL? {
        let candidates = [
            Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent(),
            HOME.appendingPathComponent("space-office")
        ]
        for c in candidates {
            if FM.fileExists(atPath: c.appendingPathComponent(".git").path) &&
               FM.fileExists(atPath: c.appendingPathComponent("app/build.sh").path) {
                return c
            }
        }
        return nil
    }

    func performUpdate() {
        if let repo = findRepoRoot() {
            notify(tr("⏳ Space Office 업데이트 중…", "⏳ Updating Space Office…"),
                   tr("최신 코드를 받아 자동으로 다시 실행할게요", "Pulling latest build & restarting…"))
            let cmd = "cd '\(repo.path)' && git pull --ff-only origin main && cd app && ./build.sh --run"
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/bin/bash")
            proc.arguments = ["-lc", cmd]
            try? proc.run()
        } else if let urlStr = latestRelease?["url"] as? String, let u = URL(string: urlStr) {
            NSWorkspace.shared.open(u)
        } else if let u = URL(string: "https://github.com/sunnyim228/space-office") {
            NSWorkspace.shared.open(u)
        }
    }

    @objc func setLang(_ s: NSMenuItem) {
        guard let k = s.representedObject as? String else { return }
        config["lang"] = k
        if let d = try? JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .withoutEscapingSlashes]) {
            try? d.write(to: DATA.appendingPathComponent("config.json"))
        }
        web.evaluateJavaScript("window.setLang&&window.setLang('\(k)')")
        push(force: true)
    }

    @objc func setSkin(_ s: NSMenuItem) {
        guard let v = s.representedObject as? [String] else { return }
        var sk = config["skins"] as? [String: String] ?? [:]; sk[v[0]] = v[1]; config["skins"] = sk
        if let d = try? JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .withoutEscapingSlashes]) {
            try? d.write(to: DATA.appendingPathComponent("config.json"))
        }
        push()
    }
    func saveConfig() {
        if let d = try? JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .withoutEscapingSlashes]) { try? d.write(to: DATA.appendingPathComponent("config.json")) }
    }
    @objc func syncAgyUsage() {
        let a = NSAlert()
        a.messageText = tr("Antigravity 사용량 맞추기", "Sync Antigravity usage")
        a.informativeText = tr("Antigravity의 Usage 화면에서 'Weekly limit'의 남은 %와 리셋까지 남은 시간을 입력해 주세요. 이 값으로 주간 사용량 기준을 맞춰요.", "Enter the 'Weekly limit' % left and time until reset from Antigravity's Usage panel.")
        let f = { (x: CGFloat, w: CGFloat, v: String) -> NSTextField in let t = NSTextField(frame: NSRect(x: x, y: 0, width: w, height: 24)); t.stringValue = v; return t }
        let left = f(0, 56, "1"), days = f(96, 40, "4"), hrs = f(156, 40, "14")
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 230, height: 28))
        for (v, x, t) in [(left, CGFloat(60), "% left"), (days, CGFloat(138), "d"), (hrs, CGFloat(198), "h")] {
            box.addSubview(v); let l = NSTextField(labelWithString: t); l.frame = NSRect(x: x, y: 3, width: 40, height: 18); box.addSubview(l)
        }
        a.accessoryView = box
        a.addButton(withTitle: tr("저장", "Save")); a.addButton(withTitle: tr("끄기", "Off")); a.addButton(withTitle: tr("취소", "Cancel"))
        NSApp.activate(ignoringOtherApps: true)
        let r = a.runModal()
        if r == .alertFirstButtonReturn {
            let remain = min(100, max(0, Double(left.stringValue) ?? 100))
            let d = Double(days.stringValue) ?? 0, h = Double(hrs.stringValue) ?? 0
            config["agyWeeklyResetAt"] = Date().timeIntervalSince1970 + d * 86400 + h * 3600
            config["agyCalibUsedPct"] = max(1, 100 - remain)
            config.removeValue(forKey: "agyWeeklyBudget")
        } else if r == .alertSecondButtonReturn {
            for k in ["agyWeeklyResetAt", "agyCalibUsedPct", "agyWeeklyBudget"] { config.removeValue(forKey: k) }
        } else { return }
        saveConfig(); lastLocalUsageScan = 0; tick()
    }
    @objc func setWeeklyReset() {
        let a = NSAlert()
        a.messageText = tr("주간 한도가 리셋되는 시각", "When does your weekly limit reset?")
        a.informativeText = tr("Claude Code 사용량 카드의 '주간' 리셋 시각을 골라 주세요. 이 시각부터 주간 사용량을 새로 셉니다.", "Pick the weekly reset time shown in Claude's usage card. Weekly usage is counted from then.")
        let day = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 130, height: 26))
        let names = Calendar.current.weekdaySymbols
        day.addItems(withTitles: names)
        let hour = NSPopUpButton(frame: NSRect(x: 140, y: 0, width: 90, height: 26))
        hour.addItems(withTitles: (0..<24).map { String(format: "%02d:00", $0) })
        day.selectItem(at: (config["weeklyResetWeekday"] as? Int ?? 6) - 1)
        hour.selectItem(at: config["weeklyResetHour"] as? Int ?? 0)
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 240, height: 28)); box.addSubview(day); box.addSubview(hour)
        a.accessoryView = box
        a.addButton(withTitle: tr("저장", "Save")); a.addButton(withTitle: tr("끄기(최근 7일)", "Off (rolling 7 days)")); a.addButton(withTitle: tr("취소", "Cancel"))
        NSApp.activate(ignoringOtherApps: true)
        let r = a.runModal()
        if r == .alertFirstButtonReturn { config["weeklyResetWeekday"] = day.indexOfSelectedItem + 1; config["weeklyResetHour"] = hour.indexOfSelectedItem }
        else if r == .alertSecondButtonReturn { config.removeValue(forKey: "weeklyResetWeekday"); config.removeValue(forKey: "weeklyResetHour") }
        else { return }
        if let d = try? JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .withoutEscapingSlashes]) { try? d.write(to: DATA.appendingPathComponent("config.json")) }
        cachedLocalClaude = nil; lastLocalUsageScan = 0; tick()
    }
    @objc func setPlan(_ s: NSMenuItem) {
        guard let k = s.representedObject as? String else { return }
        config["claudePlan"] = k
        if let d = try? JSONSerialization.data(withJSONObject: config, options: [.prettyPrinted, .withoutEscapingSlashes]) {
            try? d.write(to: DATA.appendingPathComponent("config.json"))
        }
        cachedLocalClaude = nil
        lastLocalUsageScan = 0
        tick()
    }
    @objc func toggleLogin() {
        if #available(macOS 13.0, *) { let s = SMAppService.mainApp; if s.status == .enabled { try? s.unregister() } else { try? s.register() } }
    }
    @objc func clearOffline() {
        let dir = DATA.appendingPathComponent("agents")
        let files = (try? FM.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        for f in files where f.pathExtension == "json" {
            if let j = readJSON(f), (j["state"] as? String ?? "off") == "off" { try? FM.removeItem(at: f) }
        }
        tick()
    }
    @objc func openData() { NSWorkspace.shared.open(DATA) }
    @objc func quit() { NSApp.terminate(nil) }

    // MARK: Shared JSON helpers
    var hookPath: String { DATA.appendingPathComponent("bin/hook.sh").path }
    var binMark: String { DATA.appendingPathComponent("bin").path }

    func loadJSONFile(_ url: URL) -> [String: Any]? {
        guard FM.fileExists(atPath: url.path) else { return [:] }
        guard let d = try? Data(contentsOf: url), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        return j
    }
    func backupFile(_ url: URL) {
        guard FM.fileExists(atPath: url.path) else { return }
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd-HHmmss"
        let dst = url.deletingLastPathComponent().appendingPathComponent("\(url.lastPathComponent).space-office-backup-\(f.string(from: Date()))")
        try? FM.copyItem(at: url, to: dst)
    }
    func saveJSONFile(_ obj: [String: Any], to url: URL) -> Bool {
        backupFile(url)
        try? FM.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        guard let d = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
              (try? JSONSerialization.jsonObject(with: d)) != nil,
              (try? d.write(to: url)) != nil else { return false }
        return true
    }
    func jsonContainsHook(_ url: URL) -> Bool {
        guard let s = loadJSONFile(url), let hooks = s["hooks"] as? [String: Any] else { return false }
        for (_, v) in hooks {
            guard let arr = v as? [[String: Any]] else { continue }
            for e in arr {
                if ((e["hooks"] as? [[String: Any]]) ?? []).contains(where: { ($0["command"] as? String ?? "").contains(hookPath) }) {
                    return true
                }
            }
        }
        return false
    }
    func stripOurHooks(from hooks: [String: Any]) -> [String: Any] {
        var out = hooks
        for (k, v) in hooks {
            guard let arr = v as? [[String: Any]] else { continue }
            let kept = arr.filter { e in
                !((e["hooks"] as? [[String: Any]]) ?? []).contains { ($0["command"] as? String ?? "").contains(binMark) }
            }
            if kept.isEmpty { out.removeValue(forKey: k) } else { out[k] = kept }
        }
        return out
    }
    func confirm(_ title: String, _ text: String) -> Bool {
        let a = NSAlert(); a.messageText = title; a.informativeText = text
        a.addButton(withTitle: "연결"); a.addButton(withTitle: "취소")
        NSApp.activate(ignoringOtherApps: true)
        return a.runModal() == .alertFirstButtonReturn
    }
    func alert(_ t: String) {
        let a = NSAlert(); a.messageText = "🛰 Space Office"; a.informativeText = t
        NSApp.activate(ignoringOtherApps: true); a.runModal()
    }

    // MARK: Claude Code (~/.claude/settings.json)
    var claudeSettings: URL { HOME.appendingPathComponent(".claude/settings.json") }
    let CLAUDE_EVENTS = [
        ("SessionStart", "start"), ("UserPromptSubmit", "work"),
        ("PermissionRequest", "ask"), ("Notification", "ask"),
        ("PostToolUse", "tool"), ("Stop", "done"), ("SessionEnd", "off")
    ]
    func claudeConnected() -> Bool { jsonContainsHook(claudeSettings) }
    @objc func connectClaude() {
        guard confirm("Claude Code를 연결할까요?",
                      "~/.claude/settings.json에 Space Office 훅을 추가해요. 기존 파일은 먼저 백업합니다.") else { return }
        guard var s = loadJSONFile(claudeSettings) else { alert("~/.claude/settings.json을 읽지 못했어요."); return }
        var hooks = stripOurHooks(from: s["hooks"] as? [String: Any] ?? [:])
        for (ev, st) in CLAUDE_EVENTS {
            var arr = hooks[ev] as? [[String: Any]] ?? []
            arr.append(["hooks": [["type": "command", "command": "'\(hookPath)' claude \(st)", "timeout": 5]]])
            hooks[ev] = arr
        }
        s["hooks"] = hooks
        if s["statusLine"] == nil {
            s["statusLine"] = ["type": "command", "command": "'\(DATA.appendingPathComponent("bin/statusline.sh").path)'"]
        }
        if saveJSONFile(s, to: claudeSettings) { refreshConnected(); push(); alert("Claude Code 연결 완료!") }
        else { alert("저장에 실패했어요.") }
    }
    @objc func disconnectClaude() {
        guard var s = loadJSONFile(claudeSettings) else { return }
        if let hooks = s["hooks"] as? [String: Any] {
            let cleaned = stripOurHooks(from: hooks)
            s["hooks"] = cleaned.isEmpty ? nil : cleaned
        }
        if let sl = s["statusLine"] as? [String: Any], (sl["command"] as? String ?? "").contains(binMark) {
            s.removeValue(forKey: "statusLine")
        }
        if saveJSONFile(s, to: claudeSettings) { refreshConnected(); push(); alert("Claude Code 연결을 끊었어요.") }
    }

    // MARK: Antigravity (~/.gemini/config/hooks.json)
    var agyHooksFile: URL { HOME.appendingPathComponent(".gemini/config/hooks.json") }
    func agyConnected() -> Bool {
        guard let s = loadJSONFile(agyHooksFile) else { return false }
        return s["space-office"] != nil
    }
    @objc func connectAgy() {
        guard confirm("Antigravity를 연결할까요?",
                      "~/.gemini/config/hooks.json에 Space Office 훅(출근·작업·도구·완료)을 추가해요. 기존 파일은 먼저 백업하며, 다음 대화 턴부터 🌍 지구 행성이 출근해요.") else { return }
        guard var s = loadJSONFile(agyHooksFile) else { alert("~/.gemini/config/hooks.json을 읽지 못했어요."); return }
        s["space-office"] = [
            "SessionStart": [["type": "command", "command": "'\(hookPath)' agy start", "timeout": 5]],
            "PreInvocation": [["type": "command", "command": "'\(hookPath)' agy work", "timeout": 5]],
            "PostToolUse": [["matcher": "*", "hooks": [["type": "command", "command": "'\(hookPath)' agy tool", "timeout": 5]]]],
            "Stop": [["type": "command", "command": "'\(hookPath)' agy done", "timeout": 5]]
        ]
        if saveJSONFile(s, to: agyHooksFile) {
            refreshConnected(); push()
            alert("Antigravity 연결 완료! 다음 대화 턴부터 🌍 지구 행성이 출근해서 일하는 모습을 보여줘요.")
        } else { alert("저장에 실패했어요.") }
    }
    @objc func disconnectAgy() {
        guard var s = loadJSONFile(agyHooksFile) else { return }
        s.removeValue(forKey: "space-office")
        if saveJSONFile(s, to: agyHooksFile) { refreshConnected(); push(); alert("Antigravity 연결을 끊었어요.") }
    }

    // MARK: Gemini CLI (~/.gemini/settings.json)
    var geminiSettings: URL { HOME.appendingPathComponent(".gemini/settings.json") }
    let GEMINI_EVENTS = [
        ("SessionStart", "start"), ("BeforeAgent", "work"),
        ("Notification", "ask"), ("AfterAgent", "done"), ("SessionEnd", "off")
    ]
    func geminiConnected() -> Bool { jsonContainsHook(geminiSettings) }
    @objc func connectGemini() {
        guard confirm("Gemini CLI를 연결할까요?",
                      "~/.gemini/settings.json에 Space Office 훅을 추가해요. (웹 gemini.google.com이 아니라 터미널 `gemini` CLI용입니다)") else { return }
        guard var s = loadJSONFile(geminiSettings) else { alert("~/.gemini/settings.json을 읽지 못했어요."); return }
        var hooks = stripOurHooks(from: s["hooks"] as? [String: Any] ?? [:])
        for (ev, st) in GEMINI_EVENTS {
            var arr = hooks[ev] as? [[String: Any]] ?? []
            arr.append(["matcher": "*", "hooks": [["name": "space-office-\(st)", "type": "command", "command": "'\(hookPath)' gemini \(st)", "timeout": 5000]]])
            hooks[ev] = arr
        }
        s["hooks"] = hooks
        if saveJSONFile(s, to: geminiSettings) { refreshConnected(); push(); alert("Gemini CLI 연결 완료! 터미널에서 `gemini`를 열면 🔱 해왕성 행성이 출근해요.") }
        else { alert("저장에 실패했어요.") }
    }
    @objc func disconnectGemini() {
        guard var s = loadJSONFile(geminiSettings) else { return }
        if let hooks = s["hooks"] as? [String: Any] {
            let cleaned = stripOurHooks(from: hooks)
            s["hooks"] = cleaned.isEmpty ? nil : cleaned
        }
        if saveJSONFile(s, to: geminiSettings) { refreshConnected(); push(); alert("Gemini CLI 연결을 끊었어요.") }
    }

    // MARK: Codex CLI (~/.codex/hooks.json + ~/.codex/config.toml)
    var codexHooks: URL { HOME.appendingPathComponent(".codex/hooks.json") }
    var codexConfig: URL { HOME.appendingPathComponent(".codex/config.toml") }
    let CODEX_EVENTS = [
        ("SessionStart", "start"), ("UserPromptSubmit", "work"),
        ("PermissionRequest", "ask"), ("PostToolUse", "tool"), ("Stop", "done")
    ]
    func codexConnected() -> Bool { jsonContainsHook(codexHooks) }
    @objc func connectCodex() {
        guard confirm("Codex CLI (GPT)를 연결할까요?",
                      "~/.codex/hooks.json에 Space Office 훅을 추가하고 ~/.codex/config.toml에 hooks 기능을 켜요.") else { return }
        guard var s = loadJSONFile(codexHooks) else { alert("~/.codex/hooks.json을 읽지 못했어요."); return }
        var hooks = stripOurHooks(from: s["hooks"] as? [String: Any] ?? [:])
        for (ev, st) in CODEX_EVENTS {
            var arr = hooks[ev] as? [[String: Any]] ?? []
            arr.append(["matcher": "", "hooks": [["type": "command", "command": "'\(hookPath)' codex \(st)", "timeout": 5]]])
            hooks[ev] = arr
        }
        s["hooks"] = hooks
        guard saveJSONFile(s, to: codexHooks) else { alert("hooks.json 저장에 실패했어요."); return }
        enableCodexHooksFeature()
        refreshConnected(); push()
        alert("Codex CLI 연결 완료! 터미널에서 `codex`를 열면 🔴 화성 행성이 출근해요.")
    }
    func enableCodexHooksFeature() {
        backupFile(codexConfig)
        try? FM.createDirectory(at: codexConfig.deletingLastPathComponent(), withIntermediateDirectories: true)
        var text = (try? String(contentsOf: codexConfig, encoding: .utf8)) ?? ""
        if text.contains("hooks = true") { return }
        if text.contains("[features]") {
            text = text.replacingOccurrences(of: "[features]", with: "[features]\nhooks = true # space-office")
        } else {
            if !text.isEmpty && !text.hasSuffix("\n") { text += "\n" }
            text += "\n# space-office-start\n[features]\nhooks = true\n# space-office-end\n"
        }
        try? text.write(to: codexConfig, atomically: true, encoding: .utf8)
    }
    @objc func disconnectCodex() {
        guard var s = loadJSONFile(codexHooks) else { return }
        if let hooks = s["hooks"] as? [String: Any] {
            let cleaned = stripOurHooks(from: hooks)
            s["hooks"] = cleaned.isEmpty ? nil : cleaned
        }
        if saveJSONFile(s, to: codexHooks) { refreshConnected(); push(); alert("Codex CLI 연결을 끊었어요.") }
    }
}

let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
