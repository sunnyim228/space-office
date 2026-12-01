# 🛰 Space Office

> Your AI coding agents, living in a tiny pastel space-station office on your Mac menu bar.
> 내 AI 에이전트들이 메뉴 막대 속 작은 우주 정거장 사무실에서 일하는 모습을 보여 주는 맥 앱.

**🌐 Landing page:** https://sunnyim228.github.io/space-office/
**🎬 35-second intro video:** [docs/intro.mp4](docs/intro.mp4) (also on the landing page)

- 🪙 **Zero tokens** — the app never calls an AI API. It only listens to hook signals. / 앱은 AI를 부르지 않아요 (토큰 0)
- 📡 **Real signals only** — no fake progress; unknown stays "unknown". / 실제 신호에만 움직이고, 모르면 '모름'
- 🔒 **Local only** — everything stays on your Mac. / 모든 정보는 내 맥 안에만

## States / 상태
| State | When | Looks like |
|---|---|---|
| 🚪 Off / 퇴근 | agent session ended | leaves through the airlock; desk shows "퇴근"; laptop closed |
| ☕ Idle / 대기 | session open, no task | at desk, screensaver, occasional stretch |
| ⌨ Working / 일하는 중 | prompt submitted → stop | typing; **body grows with 5-hour usage** |
| 🔋 Recovering / 회복 중 | 5-hour usage ≥ 90% | random recovery until reset (gauge = real time left) |

Recovery styles: 🍽 eat · 🔌 charge · 💤 sleep pod · 🏋 gym · 💆 massage chair · ♨ space hot spring (rare). First-time styles go into the **recovery collection** 📖.
Also: ⏱ shift timer from session start · ✦ confetti when done · 🟡 70% / 🔋 90% / 🌅 reset notifications · 🪐 10 planet skins per agent (☀ 태양이, 🌍 지구, 🪐 목성 …).

## Install (macOS 13+)
```bash
git clone https://github.com/sunnyim228/space-office
cd space-office/app && ./build.sh
open "build/Space Office.app"
```
Then right-click the 🪐 menu-bar icon → **"Claude Code 연결" (Connect Claude Code)**.
Open a new Claude Code session and a planet walks in. 🚪

Requires Xcode Command Line Tools (`xcode-select --install`). The app is ad-hoc signed; if macOS warns on first launch, right-click the app → Open.

## How it connects
- Connect adds four hooks to `~/.claude/settings.json` (`SessionStart`, `UserPromptSubmit`, `Stop`, `SessionEnd`) → `~/.space-office/bin/hook.sh`. The file is **backed up first**; **Disconnect** removes only Space Office lines.
- Hooks print nothing and always exit 0 (~0.03 s), so Claude Code is never blocked, even when the app is closed.
- Usage % and reset time come from Claude Code's status-line input (`rate_limits`, subscription plans). Connect adds a status line only if you don't already have one. Already have one? Add this inside your script: `printf '%s' "$INPUT" | ~/.space-office/bin/statusline.sh >/dev/null`.
- State files live in `~/.space-office/` (override with `SPACE_OFFICE_HOME`).

## Roadmap
Gemini CLI (`AfterAgent` hook) · Codex CLI (`notify`) · more seats · large view. See [`docs/PRD.md`](docs/PRD.md).

## Repo
- `app/` — menu-bar app (Swift + WKWebView), hooks, status line, `build.sh`
- `docs/` — landing page (GitHub Pages), intro video (`intro/intro.html` + frame-exact recorder `intro/record.swift`), PRD
- `prototype/` — the original animated design prototype

## License
Not decided yet — all rights reserved for now.
