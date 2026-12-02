# 🛰 Space Office

> **AI 4개 켜놓고 창마다 확인하느라 지쳤다면 — 맥 메뉴 막대 ☀ 한 번 눌러 3D 우주 정거장으로 들어가세요.**
> Click ☀ on your Mac menu bar to zoom straight into your AI agents' Stylized 3D space station (Claude · Antigravity · Gemini · GPT).

**🌐 Interactive Landing Page (MacBook 3D 데모):** https://sunnyim228.github.io/space-office/ · **📢 Release Notes:** [CHANGELOG.md](CHANGELOG.md) (`v0.3.3`)

> 🛸 **자동 업데이트 & 우주선 공지 내장:** 새 버전이 올라오면 메뉴바 우클릭 `🔄 업데이트 확인` 또는 우주 정거장 하늘을 지나가는 **3D 우주선 공지 배너** 클릭 한 번으로 자동 업데이트(`git pull && ./build.sh --run`)됩니다.

<p align="center">
  <img src="docs/preview.gif" width="460" alt="MacBook Menu Bar Click -> Zoom into 3D Space Office" />
  &nbsp;&nbsp;
  <img src="docs/preview_style.gif" width="195" alt="Space Office — 3D Zoom & Style Wardrobe" />
</p>

<p align="center">
  <sub>▲ 왼쪽: 맥북 작업 중 메뉴바 ☀ 클릭 → 4대 AI 사용량 &amp; Stylized 3D 우주 정거장 줌인 &nbsp;|&nbsp; 오른쪽: 행성 클릭 3D 줌인 · 3D 스타일 옷장</sub>
</p>

---

## 🤔 왜 Space Office를 써야 할까요? (4가지 이유)

| 이런 불편함이 있었다면 | Space Office가 바로 해결합니다 |
|---|---|
| 😫 **승인 창 뜬 줄도 모르고 20분 날렸다** | 권한 승인 대기 시 빨간 `✋` 배지 + **메뉴바 ☀ 아이콘 바로 아래**로 유리 알림 팝업! 완료 시 태양이 15초간 밝게 반짝입니다. |
| 📉 **어느 AI 한도가 얼마나 남았는지 모른다** | **Claude · Antigravity · Gemini · GPT(Codex)** 4대 AI의 **5시간 · 주간 잔여 에너지**를 상단 바 하나에서 실시간 확인합니다. |
| 💸 **모니터링 앱이 토큰을 먹거나 외부 전송할까 걱정된다** | **AI API 호출 0번 · 토큰 0원 · 100% 내 맥 로컬 전용.** 로컬 훅(0.03초)과 로컬 세션 로그만 읽습니다. |
| 😴 **터미널 로그만 기다리며 보는 게 지루하다** | **Stylized 3D 우주 정거장**(드래그 회전 지원)에서 일할 땐 코딩, 쉴 땐 3D 우주 온천·러닝머신·덤벨·에스프레소 바! 무료 **3D 옷장(`🎨 스타일`)** 포함. |

---

## 🧭 동작 방식 (토큰 0원 · 100% 로컬)

```mermaid
flowchart LR
  subgraph AI["🤖 내 맥의 AI 도구들"]
    C["☀ Claude Code / Desktop"]
    A["🌍 Antigravity"]
    G["🔱 Gemini App / CLI"]
    X["🔴 Codex / GPT"]
  end

  subgraph LOCAL["🔒 로컬 신호만 읽기 (외부 전송 0 · 토큰 0)"]
    H["~/.space-office/agents/*.json<br/>(로컬 훅 이벤트 &amp; 데스크톱 앱 실행 감지)"]
    L["로컬 세션 로그<br/>(Claude · AGY · Gemini · Codex 사용량)"]
  end

  subgraph APP["🛰 Space Office (macOS 메뉴바)"]
    MB["☀ 메뉴바 아이콘 + 바로 아래 유리 알림<br/>(완료 15초 반짝임 · 승인 빨간 ✋)"]
    ST["🌌 Stylized 3D 우주 정거장 (Three.js)<br/>(드래그 회전 · 3D 가구 인터랙션 · 3D 옷장)"]
  end

  C & A & G & X --> H & L
  H & L --> APP
  APP --> MB & ST
```

---

## 🪐 행성 상태 & 3D 정거장 활동

| 상태 | 언제 바뀌나요? | 3D 우주 정거장 모습 |
|---|---|---|
| 🚪 **퇴근** | 세션 종료 / 앱 닫힘 | 3D 에어락 자동문이 열리며 퇴근, 노트북 닫힘 |
| ☕ **휴식·취미** | 세션 열림, 대기 중 | ♨ 3D 우주 온천(오리 + 머리 수건) · 🏃 3D 러닝머신 질주 · 💪 3D 덤벨 · 🛋 별 빈백 · 📚 책장 독서 · ☕ 에스프레소 |
| ⌨ **일하는 중** | 프롬프트 실행 중 | 회전의자에 앉아 빛나는 3D 모니터 앞에서 타이핑 · **사용량에 따라 행성 크기 성장** |
| ✋ **확인 필요** | 권한 승인 / 입력 대기 | 빨간 `✋` 경고 링 + 메뉴바 ☀ 바로 아래 알림 팝업 |
| ✦ **완료** | 작업 완료 | 메뉴바 ☀ 15초간 반짝임 + 바로 아래 완료 알림 (클릭 시 즉시 열기) |
| 🔋 **회복 중** | 5시간 사용량 ≥ 90% | 리셋까지 랜덤 회복 6종 (📖 회복 도감 자동 수집) |

---

## 🚀 1분 설치 (macOS 13+)

```bash
git clone https://github.com/sunnyim228/space-office
cd space-office/app && ./build.sh --run
```

1. 메뉴 막대에 뜬 **☀ 태양이 아이콘**을 **우클릭**하세요.
2. **Claude Code · Antigravity · Gemini · Codex / GPT**를 클릭해 원클릭 연결하세요. *(Gemini.app / ChatGPT.app / Claude.app은 실행만 해도 자동 출근!)*
3. ☀ 아이콘을 클릭하면 **3D 우주 정거장**이 열립니다 — **마우스 드래그로 3D 회전**, **행성 클릭으로 줌인 & `🎨 스타일` 3D 코디 & `💬 대화` 바로가기**!

> Requires Xcode Command Line Tools (`xcode-select --install`). 앱은 로컬 ad-hoc 서명되며, 처음 실행 시 macOS 경고가 뜨면 앱 우클릭 → 열기를 눌러주세요.

---

## 📂 Repo Structure

- [`app/`](app/) — macOS 메뉴바 앱 ([`SpaceOffice.swift`](app/SpaceOffice.swift), [`office.html`](app/office.html), [`three.min.js`](app/three.min.js), [`hook.sh`](app/hook.sh), [`AppIcon.png`](app/AppIcon.png), [`build.sh`](app/build.sh))
- [`docs/`](docs/) — GitHub Pages 랜딩 페이지 ([`index.html`](docs/index.html)), 라이브 3D 웹 데모 ([`demo/office.html`](docs/demo/office.html)), 프리뷰 GIF ([`preview.gif`](docs/preview.gif), [`preview_style.gif`](docs/preview_style.gif))
- [`prototype/`](prototype/) — 초기 디자인 프로토타입

## License
아직 정하지 않았어요 — 지금은 모든 권리 보유. · Not decided yet — all rights reserved for now.
