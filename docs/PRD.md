# PRD — Space Office v0.5

## 1. Problem
Running several AI coding agents means repeatedly checking terminals to know who is working, when a task finished, how much usage is left, and when limits reset.

## 2. Solution
A small macOS menu-bar app. Each agent is a pixel planet in a tiny space-station office. It works, grows with usage, recovers when tired, and celebrates when done. The app makes **no AI calls** (0 tokens) and keeps all data on `127.0.0.1`.

## 3. Goals / Non-goals
**Goals**
- G1 First planet moving within 3 minutes of install (detect → one-click connect)
- G2 Zero tokens, near-zero idle CPU
- G3 Never block the agent: if the app is off or broken, the tools keep working
- G4 Local only

**Non-goals (v1)**: chatting with agents, Windows/Linux, accounts, cloud sync, web chat apps without a local signal path.

## 4. Screen
- Menu-bar icon: orbit icon; each agent is a small planet in its chosen color; only working planets orbit; ✦ on done.
- Popup (~360×330): one-line remaining usage (+ reset countdown) · mini office · footer (on shift / working count, "open large view").
- Hover a planet → card: state, task, shift time, usage bars (or "unknown").

## 5. States (driven only by real signals)
| State | Trigger | Visual |
|---|---|---|
| Off | process/session ended | leaves through the airlock; "off" sign; laptop closed |
| Idle | running, no active task | at desk, screensaver, occasional stretch |
| Working | task start → stop | typing; body size = 5-hour usage % (unknown usage → base size) |
| Recovering | usage ≥ 90% (or a limit-hit signal, if the tool provides one) | random activity until reset; gauge = time to reset |

Alerts: 70% yellow · 90% red (goes to recover) · reset → "Recovered! Back to work!" (menu-bar flash + macOS notification, permission asked once).

## 6. Features
| ID | Feature | Done when |
|---|---|---|
| F1 | Auto-detect installed agents | list shows found tools and config paths |
| F2 | One-click connect / disconnect | hooks added with backup; disconnect removes only our lines |
| F3 | Local receiver | start/stop signals reflected within 1 s |
| F4 | Mini office | per-agent desk, states above |
| F5 | Done celebration | walks forward + confetti |
| F6 | Usage & reset | Claude Code status-line `rate_limits`; otherwise "unknown" |
| F7 | Hover cards | state, task, shift time, usage |
| F8 | Shift timer | starts when the agent turns on |
| F9 | Random recovery + collection | 6 styles incl. one rare; collection counter |
| F10 | Skins | any planet per agent |
| F11 | Notifications | 70/90/reset |
| F12 | Launch at login | toggle |

## 7. Token & stability requirements
- No AI API calls. Hook scripts print nothing (no context pollution) and exit 0 within 0.2 s even if the app is down.
- Back up any config before editing; validate after; roll back on failure.
- Missing fields → "unknown", never crash. Minimal dependencies (Swift + WebKit).

## 8. Connection notes (to verify in M0)
- Claude Code: hooks (command hooks get JSON on stdin); status line input `rate_limits.five_hour/seven_day.used_percentage`, `resets_at` (epoch s) — subscription plans, after first response; some versions reportedly omitted it.
- Gemini CLI: `AfterAgent` hook (end of agent loop) — default enablement differs by version.
- Codex CLI: `notify` command on turn completion — from community docs, to verify.

## 9. Milestones
M0 verify fields · M1 menu-bar app + Claude Code · M2 Gemini CLI + usage · M3 detect/connect/auto-start · M4 polish + public release
