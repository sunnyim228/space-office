<div align="center">

# 🛰 Space Office

**맥북 위 투명 플로팅 3D AI 오피스 & `⌥⇧Space` 관제탑**
<br/>
<sub>Claude Code · Antigravity · Gemini · Codex(GPT) — 100% 로컬 · API 토큰 0원</sub>

<p align="center">
  <a href="https://sunnyim228.github.io/space-office/"><b>🌐 라이브 미리보기</b></a>
  &nbsp;·&nbsp;
  <a href="#설치하기"><b>🚀 1분 설치</b></a>
  &nbsp;·&nbsp;
  <a href="CHANGELOG.md"><b>v0.5.0 변경 내역</b></a>
</p>

<br/>

<img src="docs/preview_floating.png" width="760" alt="Space Office — 바탕화면 위 투명 플로팅 3D AI 오피스" />

</div>

---

## 핵심 기능

- **투명 플로팅 3D 오피스 & 궤도 로켓** — 배경 창 없이 3D 우주 사무실만 맥북 창 위에 떠 있습니다. 드래그 이동, `🔄` 회전, 줌 슬라이더, `👻` 클릭 투과, `🚀` 로켓 접기(켜진 AI 행성 공전)를 지원합니다.
- **메뉴바 AI 관제탑 (`⌥⇧Space`)** — 어느 앱에서든 단축키로 즉시 열려 진행 중인 세션, `🌿 Git 브랜치`, 최근 도구 타임라인, `1~4` 키 점프, 빠른 지시, `🔁` 원클릭 AI 인계, 4대 AI 사용량·회복 시간, `📊` 오늘의 리포트를 한곳에서 관리합니다.
- **100% 로컬 · API 토큰 0원** — AI API를 호출하거나 외부로 코드를 전송하지 않고, 내 맥의 로컬 훅과 세션 로그만 읽습니다.

<br/>

<table>
  <tr>
    <td align="center" width="56%">
      <img src="docs/preview_rocket.png" width="440" alt="투명 궤도 로켓 모드" /><br/>
      <sub><b>로켓 모드</b> · 켜져 있는 AI 행성이 로켓 주변을 공전</sub>
    </td>
    <td align="center" width="44%">
      <img src="docs/preview_dashboard.png" width="320" alt="메뉴바 AI 관제탑" /><br/>
      <sub><b>AI 관제탑 (<code>⌥⇧Space</code>)</b> · 세션 · 인계 · 4대 AI 사용량</sub>
    </td>
  </tr>
</table>

---

## 설치하기

macOS 13+ 및 Xcode Command Line Tools가 필요합니다.

```bash
git clone https://github.com/sunnyim228/space-office
cd space-office/app && ./build.sh --run
```

1. 메뉴바 `☀` 아이콘을 **우클릭 → 에이전트 연결**로 Claude Code · Antigravity · Gemini · Codex를 원클릭 연결하세요.
2. `Claude.app` · `Gemini.app` · `ChatGPT.app`은 실행해 두기만 해도 자동 인식됩니다.

---

<div align="center">
<sub>macOS 13+ · Swift + WKWebView + Three.js · <a href="CHANGELOG.md">Changelog</a></sub>
</div>
