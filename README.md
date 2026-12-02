# 🛰 Space Office

> **Your AI coding agents, living in a tiny luminous space-station office on your Mac menu bar.**
> 내 AI 에이전트들이 맥 메뉴 막대 속 작은 우주 정거장 사무실에서 일하고, 운동하고, 온천욕하며 지내는 앱.

**🌐 Live Demo & Landing Page:** https://sunnyim228.github.io/space-office/ · **🎬 Intro Video:** [docs/intro.mp4](docs/intro.mp4)

<p align="center">
  <img src="docs/preview.gif" width="380" alt="Space Office — Live Cosmic Station" />
  &nbsp;&nbsp;
  <img src="docs/preview_style.gif" width="215" alt="Space Office — Zoom & Style Wardrobe" />
</p>

<p align="center">
  <sub>▲ 왼쪽: 실시간 우주 정거장 (업무 · 온천 반신욕 · 러닝머신 · 덤벨 · 자동 밤낮/오로라) &nbsp;|&nbsp; 오른쪽: 행성 클릭 줌인 · 5시간/주간 사용량 · 🎨 스타일 옷장</sub>
</p>

---

## ✨ Why Space Office?

| Feature | Description |
|---|---|
| 🪙 **Zero AI Tokens** | 앱은 AI API를 한 번도 호출하지 않습니다. 로컬 훅 신호와 로컬 로그만 읽습니다. |
| 🤖 **4-Agent Multi-Connect** | **Claude Code · Antigravity · Gemini (App & CLI) · Codex / GPT** 원클릭 연결 & 데스크톱 앱 자동 감지 |
| 🌌 **Automatic Cosmos** | 맥 시계에 맞춰 **일출 · 낮 · 노을 · 밤**과 **맑음 · 오로라 · 유성우 · 별가루**가 자동 순환 |
| 🛋 **Stylized 3D Station** | Three.js 기반 파스텔 클레이 3D · 마우스 드래그 회전 · 책상 타이핑, 러닝머신 질주, 3D 덤벨, 빈백 휴식, 오리 우주 온천 반신욕 |
| 🎨 **3D Luminous Planets & Wardrobe** | 부드럽게 빛나는 3D 행성 + **옷 6종 · 모자 8종 · 안경 4종 · 소품 4종** 실시간 3D 자유 코디 (`🎨 스타일`) |
| 💬 **4-Agent Usage & One-Click Jump** | Claude · Antigravity · Gemini · GPT(Codex) 4대 사용량 바 · 클릭 3D 줌인 & **`💬 대화`**로 실제 AI 앱 바로 열기 |

---

## 🧭 How It Works (Zero Tokens, 100% Local)

```mermaid
flowchart LR
  subgraph AI["🤖 Your Local AI Tools"]
    C["☀ Claude Code / Desktop"]
    A["🌍 Antigravity"]
    G["🔱 Gemini App / CLI"]
    X["🔴 Codex / GPT"]
  end

  subgraph LOCAL["🔒 Local Signals on Mac (0 API Calls)"]
    H["~/.space-office/agents/*.json<br/>(Hook Events & Desktop App Presence)"]
    L["Local Session Logs<br/>(5h & 7d Token Usage Estimate)"]
  end

  subgraph APP["🛰 Space Office (macOS Menu Bar)"]
    MB["☀ Sun Captain Icon<br/>(15s Supernova Glow on Done · Red ✋ on Approval)"]
    ST["🌌 Isometric Cosmic Station<br/>(Luminous Planets · Furniture · 🎨 Wardrobe)"]
  end

  C & A & G & X --> H
  C & A --> L
  H & L --> APP
  APP --> MB & ST
```

---

## 🪐 Planet States & Activities

| State | Trigger | What happens in Space Office |
|---|---|---|
| 🚪 **Off / 퇴근** | 세션 종료 / 앱 닫힘 | 에어락 자동문으로 퇴근, 책상에 `퇴근` 팻말, 노트북 닫힘 |
| ☕ **Idle / 휴식·취미** | 세션 열림, 대기 중 | 정거장 자율 산책 — ☕ 에스프레소, 📚 책장 독서, 🛋 빈백 휴식, 🏃 러닝머신, 💪 덤벨, 🍜 라면, ♨ 오리 온천 반신욕 |
| ⌨ **Working / 일하는 중** | 프롬프트 실행 중 | 책상 모니터 앞에서 타이핑(화면 빛 반사 + `{ }` 코드 스파크) · **5시간 사용량에 비례해 몸 크기 성장** |
| ✋ **Needs Input / 확인 필요** | 권한 승인 / 입력 대기 | 빨간 `✋` 경고 파동 + 메뉴바 빨간 알림 배지 깜빡임 |
| ✦ **Done / 완료** | 작업 완료 | 컨페티 축하 + **메뉴바 태양이 15초간 밝게 반짝임** (클릭 시 즉시 해제) |
| 🔋 **Recovering / 회복 중** | 5시간 사용량 ≥ 90% | 리셋까지 휴게실·온천·수면 캡슐·운동실 회복 (게이지 = 리셋까지 남은 시간) |

> 📖 처음 보는 회복 행동은 **회복 도감 (6종)** 에 자동 수집됩니다: 🍽 밥 · 🔌 에너지 충전 · 💤 수면 캡슐 · 🏋 운동 · 💆 마사지 의자 · ♨ 우주 온천(희귀).

---

## 🗺 Station Zone Map

```text
┌────────────────────────────────────────────────────────┐
│  🔭 Portholes · 🚀 Space Poster · 🏆 Shelf · ⏰ Clock   │
│  📚 Bookshelf      [ ⌨ Work Zone: 3~4 Desks + 🗺 Board ] │
│  🛋 Star Beanbag                         🚪 Airlock     │
│  💤 Sleep Pod   💆 Massage   ⚡ Charger   💧 Cooler     │
│  ☕ Espresso    🍜 Table                               │
│  🧊 Fridge      ♨ Hot Spring   🧘 Yoga+Dumbbells  🏃 Gym │
└────────────────────────────────────────────────────────┘
```

---

## 🚀 Install (macOS 13+)

```bash
git clone https://github.com/sunnyim228/space-office
cd space-office/app && ./build.sh --run
```

1. 메뉴 막대에 뜬 **☀ 태양이 아이콘**을 **우클릭**하세요.
2. **Claude Code · Antigravity · Gemini · Codex / GPT**를 클릭해 원클릭 연결하세요. *(Gemini.app / ChatGPT.app / Claude.app 데스크톱 앱은 실행만 해도 자동 출근합니다!)*
3. 행성을 클릭하면 **줌인 + 5시간/주간 잔여량 + `🎨 스타일` 옷장 + `💬 대화` 바로가기**를 쓸 수 있습니다.

> Requires Xcode Command Line Tools (`xcode-select --install`). 앱은 로컬 ad-hoc 서명되며, 처음 실행 시 macOS 보안 경고가 뜨면 앱 우클릭 → 열기를 눌러주세요.

---

## 🔌 How Each Agent Connects

- **Claude Code / Desktop**: `~/.claude/settings.json`에 훅(`SessionStart`, `UserPromptSubmit`, `PermissionRequest`, `Notification`, `PostToolUse`, `Stop`, `SessionEnd`)과 `statusLine`을 안전하게 백업 후 추가합니다. Claude Desktop처럼 CLI statusLine이 없는 환경에서도 `~/.claude/projects/*/*.jsonl`을 백그라운드 고속 스캔해 **5시간 & 주간(7일)** 잔여량을 표시합니다 (우클릭 → `📊 Claude 플랜 기준`에서 Pro / Max 5x / Max 20x 선택).
- **Antigravity**: `~/.gemini/config/hooks.json`에 공식 라이프사이클 훅(`SessionStart`, `PreInvocation`, `PostToolUse`, `Stop`)을 연결하고 로컬 트랜스크립트 로그에서 5시간 토큰 활동량을 집계합니다.
- **Gemini (App & CLI)**: `Gemini.app` 실행 시 자동 감지 + `~/.gemini/settings.json`에 CLI 훅 연결 (`hook.sh`는 Gemini JSON 훅 규격에 맞춰 `{}` 반환).
- **Codex / GPT**: `Codex.app` / `ChatGPT.app` 자동 감지 + `~/.codex/hooks.json` 및 `~/.codex/config.toml` (`[features] hooks = true`) 연결.
- 모든 상태 파일은 `~/.space-office/`에 저장됩니다 (`SPACE_OFFICE_HOME` 환경변수로 변경 가능).

---

## 📂 Repo Structure

- [`app/`](app/) — macOS 메뉴바 앱 ([`SpaceOffice.swift`](app/SpaceOffice.swift), [`office.html`](app/office.html), [`hook.sh`](app/hook.sh), [`AppIcon.png`](app/AppIcon.png), [`build.sh`](app/build.sh))
- [`docs/`](docs/) — GitHub Pages 랜딩 페이지 ([`index.html`](docs/index.html)), 웹 라이브 데모 ([`demo/office.html`](docs/demo/office.html)), 프리뷰 GIF ([`preview.gif`](docs/preview.gif), [`preview_style.gif`](docs/preview_style.gif)), 인트로 영상 ([`intro.mp4`](docs/intro.mp4)), PRD
- [`prototype/`](prototype/) — 초기 디자인 프로토타입

## License
아직 정하지 않았어요 — 지금은 모든 권리 보유. · Not decided yet — all rights reserved for now.
