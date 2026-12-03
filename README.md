<div align="center">

# 🛰 Space Office

**여러 AI를 동시에 쓰는 macOS 개발자를 위한 3D 메뉴 막대 우주 정거장**
<br/>
<sub>Claude Code · Antigravity · Gemini · Codex(GPT)의 상태와 한도를 토큰 0원으로 한눈에</sub>

<p align="center">
  <a href="https://github.com/sunnyim228/space-office"><img src="https://img.shields.io/badge/macOS-13%2B-2A2550?style=flat-square&logo=apple&logoColor=white" height="22" alt="macOS 13+" /></a>
  <a href="CHANGELOG.md"><img src="https://img.shields.io/badge/version-v0.4.1-7A5CD6?style=flat-square" height="22" alt="v0.4.1" /></a>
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

<img src="docs/preview.gif" width="640" alt="Space Office — 메뉴 막대 클릭부터 3D 우주 정거장 줌인까지" />

<br/>
<sub>메뉴 막대의 <code>☀</code> 아이콘을 누르면 4대 AI 사용량과 살아 움직이는 3D 우주 정거장이 바로 열립니다.</sub>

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
    <td align="center" width="50%">
      <img src="docs/preview_overview.png" width="380" alt="3D 우주 정거장 전체 화면" /><br/>
      <sub><b>3D 궤도 우주 정거장</b><br/>파스텔 성운 · 태양광 패널 날개 · 오늘의 항해 시간 · 4대 AI 상단 바</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/preview_chat.png" width="380" alt="행성 클릭 줌인 및 개성 대화 리액션" /><br/>
      <sub><b>행성 클릭 줌인 &amp; 대화 리액션</b><br/>토큰 성장 단계 배지 · AI별 개성 대화 · 3D 별빛 리액션 &amp; 스타일 옷장</sub>
    </td>
  </tr>
</table>

---

<a id="features"></a>
## 주요 기능

| 영역 | 내용 |
|---|---|
| **🌌 3D 궤도 우주 정거장** | Three.js 기반 Stylized 3D 공간. 파스텔 성운·부유 크리스탈 소행성·태양광 패널 날개·회전 위성 안테나가 맥 시계(일출·낮·노을·밤)에 맞춰 변합니다. 드래그로 회전하고 스크롤로 자유롭게 줌인할 수 있습니다. |
| **🔔 메뉴바 바로 아래 유리 알림** | 권한 승인이 필요하면 빨간 `✋` 배지와 함께 메뉴 막대 `☀` 바로 아래로 반투명 유리 알림이 내려옵니다. 오른쪽 **`확인 ↗` / `열기 ↗`** 버튼으로 팝오버를 거치지 않고 바로 해당 AI 앱으로 전환되며, 본문을 누르면 해당 행성으로 자동 줌인됩니다. |
| **📊 4대 AI 통합 사용량** | **Claude · Antigravity · Gemini · Codex(GPT)**의 5시간·주간 잔여 에너지를 상단 바 하나에서 실시간으로 확인합니다. 데스크톱 앱(`Claude.app`, `Gemini.app`, `ChatGPT.app`)은 실행만 해두어도 자동으로 출근합니다. |
| **🌱→🌌 행성 성장·성숙 진화** | 토큰을 써갈수록 행성이 **풋풋기(0~25%, 초록 새싹) → 청년기(25~50%, 궤도 고리) → 완숙기(50~75%, 공전 미니 달) → 현자기(75%+, 이중 고리·황금 광채)**로 자라고 성숙해지며, 단계마다 몸집이 0.7배 → 1.25배로 확연히 커집니다. 한도가 리셋되면 다시 풋풋한 새싹으로 돌아옵니다. |
| **💬 심플한 작업 말풍선 &amp; 3D 리액션** | 행성을 클릭하면 현재 작업·상태를 간결한 한 줄로 보여주고, 하단 **`📁 프로젝트 · 열기 ↗`** 통합 바로 해당 AI 앱을 바로 열 수 있습니다. 행성을 다시 클릭하거나 아바타(`✨`)를 누르면 AI별 개성 대사와 360° 점프 회전·별빛 축포 등 3D 리액션을 보여줍니다. |
| **🚀 오늘의 항해 시간 &amp; 꼭 할 일** | 맥이 깨어 활동한 시간을 `🚀 항해 01:24 · 38.6k km`처럼 우주 항해 기록으로 남기며(절전 시 일시정지, 2시간마다 휴식 알림), 하단 **`📌 오늘 할 일`**에 핵심 목표 1~3개를 고정해 완료 시 3D 축포를 터뜨릴 수 있습니다. |
| **🎨 무료 3D 스타일 옷장 &amp; 자동 업데이트** | 옷 6종 · 모자 8종 · 안경 4종 · 소품 4종을 무료로 조합해 실시간 3D로 꾸밀 수 있습니다. 메뉴바 우클릭으로 **한국어 / English** 전환 및 원클릭 업데이트를 지원합니다. |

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
