# 🛰 Space Office

> Your AI coding agents, living in a tiny pastel space station on your Mac menu bar.
> 내 AI 에이전트들이 메뉴 막대 속 작은 우주 정거장 사무실에서 일하는 모습을 보여 주는 맥 앱.

**Status: design prototype (no app yet).** Open `prototype/index.html` in a browser to see the animated mock-up.
**상태: 시안 단계 (앱은 아직 없음).** `prototype/index.html`을 브라우저로 열면 움직이는 시안을 볼 수 있어요.

## What it does / 하는 일
- Each connected agent (Claude Code, Gemini CLI, Codex CLI, or your own) becomes a pixel planet at a desk.
  연결한 에이전트(클로드 코드·제미나이 CLI·Codex CLI·직접 추가)마다 픽셀 행성 직원이 하나씩 생겨요.
- It moves **only on real signals** from the tools (hooks / status line) — no fake progress, no guessed numbers.
  도구가 보내는 **실제 신호에만** 움직여요. 가짜 진행률이나 지어낸 숫자는 없어요.
- The app itself calls **no AI API** — zero tokens. Everything stays on `127.0.0.1`.
  앱 자체는 AI를 부르지 않아요 (토큰 0). 모든 정보는 내 컴퓨터 안에만.

## States / 상태
| State | When | Looks like |
|---|---|---|
| 🚪 Off / 퇴근 | agent not running | desk empty, laptop closed |
| ☕ Idle / 대기 | running, no task | screensaver, stretching |
| ⌨ Working / 일하는 중 | task in progress | typing; **body grows with usage** |
| 🔋 Recovering / 회복 중 | usage ≥ 90% | random recovery: 🍽 eat · 🔌 charge · 💤 sleep pod · 🏋 gym · 💆 massage chair · ♨ space hot spring (rare) — gauge = time until reset |

- ⏱ Shift timer from the moment an agent starts. / 켠 순간부터 근무 시간 표시
- 🌅 "Recovered! Back to work!" menu-bar flash + macOS notification when limits reset. / 리셋되면 메뉴 막대 알림
- 📖 Recovery collection: discover all recovery styles. / 회복 도감
- 🪐 Pick any planet skin for each agent. / 행성 모습 고르기

## Usage data / 사용량
- Claude Code: `rate_limits` (5-hour / 7-day %, `resets_at`) from the status line input — subscription plans only; shown as "unknown" when absent.
- Other tools: shown as "unknown" unless the tool reports it.

## Roadmap
See [`docs/PRD.md`](docs/PRD.md).
- M0 verify hook / status-line fields · M1 menu-bar app + Claude Code · M2 Gemini CLI + usage · M3 one-click connect + auto-start · M4 public release

## License
TBD.
