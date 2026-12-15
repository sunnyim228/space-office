<div align="center">

# 🛰 Space Office

**여러 AI를 동시에 쓰는 macOS 개발자를 위한 투명 플로팅 3D 우주 사무실 & AI 관제탑**
<br/>
<sub>Claude Code · Antigravity · Gemini · Codex(GPT)의 작업·승인·대답·한도를 토큰 0원으로 한눈에 지휘하세요</sub>

<p align="center">
  <a href="https://github.com/sunnyim228/space-office"><img src="https://img.shields.io/badge/macOS-13%2B-2A2550?style=flat-square&logo=apple&logoColor=white" height="22" alt="macOS 13+" /></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/version-v0.5.0-7A5CD6?style=flat-square" height="22" alt="v0.5.0" /></a>
  <a href="#how-it-works"><img src="https://img.shields.io/badge/AI%20Tokens-0%20(100%25%20Local)-2FBF8A?style=flat-square" height="22" alt="0 Tokens Local" /></a>
  <a href="#features"><img src="https://img.shields.io/badge/Language-한국어%20%7C%20English-4F7BE0?style=flat-square" height="22" alt="Korean and English" /></a>
</p>

<p align="center">
  <a href="https://sunnyim228.github.io/space-office/"><b>🌐 라이브 3D 랜딩 페이지</b></a>
  &nbsp;·&nbsp;
  <a href="#install"><b>🚀 1분 설치하기</b></a>
  &nbsp;·&nbsp;
  <a href="CHANGELOG.md"><b>📢 업데이트 기록</b></a>
</p>

<br/>

<img src="docs/preview_floating.png" width="680" alt="Space Office v0.5.0 — 바탕화면 위 투명 플로팅 3D 우주 사무실" />

<br/>
<sub>창 틀·배경 없이 3D 우주 사무실만 맥북 창 위에 떠 있습니다. 드래그 이동 · <code>🔄</code> 회전 · 줌 슬라이더 · <code>👻</code> 클릭 투과 · <code>🚀</code> 로켓 접기를 바로 써보세요.</sub>

<br/><br/>

<img src="docs/growth.gif" width="420" alt="사용량이 오를수록 행성이 새싹에서 고리·달·후광을 가진 현자로 자라는 모습" />

<br/>
<sub>사용량이 오를수록 행성이 풋풋기 → 청년기 → 완숙기 → 현자기로 자랍니다 (실제 앱 화면 녹화).</sub>

</div>

---

## 왜 만들었나요?

Claude, Antigravity, Gemini, GPT를 동시에 띄워두고 일하다 보면 비슷한 불편을 자주 겪게 됩니다.

- **승인 요청을 뒤늦게 발견하는 일** — 브라우저나 다른 창을 보고 있는 사이 권한 승인 창이 떠 있어 10~20분을 그대로 날리곤 합니다.
- **한도가 갑자기 끊기는 일** — 지금 어느 AI에 여유가 남았는지 알기 위해 앱과 터미널을 일일이 오가야 합니다.
- **오래 일하고도 흐름을 놓치는 일** — 몇 시간째 화면만 보고 있었는지, 오늘 꼭 끝내야 할 일이 무엇이었는지 흐려지기 쉽습니다.

**Space Office**는 이 세 가지를 맥 메뉴 막대의 작은 `☀` 아이콘 하나로 묶었습니다.
AI API를 단 한 번도 호출하지 않고 내 맥의 로컬 훅과 세션 로그만 읽기 때문에 **추가 토큰 비용은 0원**, 외부로 전송되는 코드도 **0바이트**입니다.

---

## 화면 미리보기

<table>
  <tr>
    <td align="center" width="54%">
      <img src="docs/preview_rocket.png" width="420" alt="궤도 로켓 접기 및 메뉴바 AI 관제탑 동시 화면" /><br/>
      <sub><b>🚀 궤도 로켓 + 🛰 메뉴바 AI 관제탑 (<code>⌥⇧Space</code>)</b><br/>로켓으로 접으면 작업 중인 행성이 천천히 공전하고, 관제탑에서 4대 AI를 즉시 지휘합니다</sub>
    </td>
    <td align="center" width="46%">
      <img src="docs/preview_dashboard.png" width="330" alt="메뉴바 AI 관제탑 상세 화면" /><br/>
      <sub><b>🛰 메뉴바 AI 관제탑 상세</b><br/>빠른 지시 · 🌿 Git 브랜치 · 최근 도구 타임라인 · 🔁 원클릭 AI 인계 · 4대 AI 사용량 &amp; 리포트</sub>
    </td>
  </tr>
</table>

---

<a id="features"></a>
## 주요 기능

| 영역 | 내용 |
|---|---|
| **🚀 투명 플로팅 3D 우주 사무실** | 창 틀·배경 없이 **3D 우주 정거장만** 맥북 창 위에 둥둥 떠 있습니다. 드래그로 120Hz 네이티브 이동, `🔄`(또는 `Shift+드래그`)로 3D 회전, 줌 슬라이더(`55%~150%`), **`👻` 클릭 통과(고스트 모드)**를 지원하며 **`🚀`로 접으면 작업 중인 행성이 천천히 공전하는 투명 로켓트**가 됩니다. |
| **🛰 메뉴바 전용 AI 관제탑 (`⌥⇧Space`)** | 어느 앱에서든 **`Option + Shift + Space`**로 즉시 열리는 상세 관제 대시보드. 동시 진행 중인 다중 세션을 **✋ 승인 필요 · 🟢 진행 중 · 🟣 완료 보고 · 🔵 대기**로 분류하고 **`1~4` 키 점프 · 🌿 Git 브랜치 · 최근 도구 타임라인 · 3분 무응답(Stall) 경고**를 보여줍니다. |
| **🚀 빠른 지시 & 🔁 AI 인수인계 (Handoff)** | 관제탑 상단 1줄 입력창에서 가장 여유로운 AI를 자동 추천해 복사·점프하고, 한도 도달 시 **`🔁` 버튼** 한 번으로 프로젝트·브랜치·작업·직전 AI 마지막 답변을 인수인계 프롬프트로 복사해 여유 AI 창을 바로 엽니다. |
| **📊 4대 AI 사용량 · 회복 시간 · 오늘의 리포트** | **Claude · Antigravity · Gemini · Codex(GPT)**의 실제 한도 도달 감지·정확한 회복 카운트다운을 2×2 카드로 표시하고, **`📊 오늘의 리포트`** 탭에서 완료 건수·AI별 활약 비율·타임라인을 마크다운으로 1클릭 복사합니다. |
| **🎨 살아있는 3D 펫 & 뒷벽 LED 전광판** | 할당량이 차오르면 행성이 **과열 코랄·레드 색으로 달아오르며 땀을 흘리고**, 한도 도달 시 노트북을 닫고 휴식합니다. 여유로운 행성은 **그림 그리기 🎨 · 요리 🍳 · 요가 🧘 · 티타임 ☕ · 온천 ♨**을 즐기며, 행성 더블클릭으로 무료 3D 스타일 옷장·말 걸기를 열 수 있습니다. |
| **🔔 실제 대답 유리 알림 & 사운드 구분** | 권한 승인(`Ping`)·작업 완료(`Glass` + **실제 AI 마지막 대답 1줄**) 유리 배너가 메뉴바 아래로 내려오며, 오른쪽 **`확인 ↗` / `열기 ↗`** 버튼으로 즉시 앱을 전환합니다. (우클릭에서 알림 소리 음소거 및 한/영 전환 지원) |

---

<a id="how-it-works"></a>
## 동작 방식 (토큰 0원 · 100% 로컬)

Space Office는 어떤 AI 모델도 호출하지 않습니다. 에이전트 훅이 로컬 파일(`~/.space-office/`)에 짧은 상태 JSON을 기록하면, 메뉴바 앱이 이를 읽어 3D 정거장에 반영합니다.

```mermaid
flowchart LR
  A["☀ Claude · 🌍 Antigravity<br/>🔱 Gemini · 🔴 Codex/GPT"] -->|로컬 훅 & 로컬 세션 로그| B["🔒 ~/.space-office/<br/>(외부 전송 0 · 토큰 0)"]
  B --> C["🛰 Space Office (macOS 메뉴바)<br/>유리 알림 · 3D 우주 정거장 · 항해 시간"]
```

---

<a id="install"></a>
## 설치 및 시작하기 (macOS 13+)

```bash
git clone https://github.com/sunnyim228/space-office
cd space-office/app && ./build.sh --run
```

1. **에이전트 연결**: 메뉴 막대에 뜬 `☀` 아이콘을 **우클릭**해 사용 중인 AI를 원클릭으로 연결하세요. *(기존 설정 파일은 자동으로 백업됩니다.)*
2. **언어 및 플랜 설정**: 우클릭 메뉴에서 **한국어 / English** 전환과 Claude 플랜 기준(Pro / Max)을 언제든 바꿀 수 있습니다.
3. **자동 업데이트**: 새 버전이 올라오면 하늘을 지나가는 3D 우주선 배너나 우클릭 **`🔄 업데이트 확인`**으로 바로 최신 버전을 받을 수 있습니다.

> **참고**: 빌드에 Xcode Command Line Tools(`xcode-select --install`)가 필요합니다. 로컬 ad-hoc 서명 앱이므로 첫 실행 시 macOS 보안 경고가 뜨면 `Space Office.app` 우클릭 → **열기**를 눌러주세요.

---

## 프로젝트 구조

- [`app/`](app/) — macOS 네이티브 메뉴바 앱 ([`SpaceOffice.swift`](app/SpaceOffice.swift), [`office.html`](app/office.html), [`three.min.js`](app/three.min.js), [`hook.sh`](app/hook.sh), [`build.sh`](app/build.sh))
- [`docs/`](docs/) — GitHub Pages 랜딩 페이지 ([`index.html`](docs/index.html)), 라이브 3D 데모 ([`demo/office.html`](docs/demo/office.html)), 프리뷰 이미지/GIF
- [`version.json`](version.json) · [`CHANGELOG.md`](CHANGELOG.md) — 자동 업데이트 메타데이터 및 버전별 변경 내역

---

## License

아직 라이선스를 확정하지 않았습니다 — 현재는 모든 권리를 보유합니다. *(All rights reserved for now.)*
