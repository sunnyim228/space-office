<div align="center">

# 🛰 Space Office

<b>내 AI 에이전트들의 작은 우주 사무실</b><br>
<sub>Your AI coding agents, living in a tiny space-station office on your Mac menu bar</sub>

<img src="docs/readme/hero.gif" width="600" alt="Space Office — menu bar popup with a pixel-planet office">

<br>

🪙 <b>토큰 0</b> &nbsp;·&nbsp; 📡 <b>실제 신호로만</b> &nbsp;·&nbsp; 🔒 <b>내 맥 안에서만</b> &nbsp;·&nbsp; 🪐 <b>행성 10종</b>

[🌐 랜딩 페이지](https://sunnyim228.github.io/space-office/) &nbsp;|&nbsp; [🎬 35초 소개 영상](docs/intro.mp4) &nbsp;|&nbsp; [⚡ 설치](#-설치--install)

</div>

---

<table>
<tr>
<td width="50%"><img src="docs/readme/tokens.gif" alt="Zero tokens"></td>
<td width="50%">

### 01 · 지켜보는 앱은 토큰을 쓰지 않아요
Space Office는 AI를 한 번도 부르지 않아요. 에이전트가 일을 시작하고 끝낼 때 보내는 작은 <b>신호(훅)</b>만 받아요.

> <b>왜?</b> 아끼려고 보는 화면이 토큰을 먹으면 앞뒤가 안 맞으니까요.

<sub>No AI API calls — it only listens to hook signals.</sub>
</td>
</tr>
<tr>
<td>

### 02 · 움직임 하나하나에 이유가 있어요
🚪 <b>퇴근</b> 꺼짐 · ☕ <b>대기</b> 켜짐·일 없음 · ⌨ <b>일하는 중</b> · 🔋 <b>회복 중</b>

> <b>왜?</b> 귀여운 움직임이 가짜면 믿을 수 없어요. 행성은 도구가 보낸 실제 신호에만 움직이고, 모르는 건 '모름'이라고 말해요.

<sub>Four honest states, driven only by real signals.</sub>
</td>
<td><img src="docs/readme/states.gif" alt="Four states"></td>
</tr>
<tr>
<td><img src="docs/readme/size.gif" alt="Body grows with usage"></td>
<td>

### 03 · 쓸수록 몸이 커져요
5시간 사용량만큼 행성이 통통해져요. <b>70%</b> 🟡 조심 알림, <b>90%</b>면 일을 멈추고 회복하러 가요.

> <b>왜?</b> 숫자는 안 보게 돼도 몸집은 한눈에 들어오니까요.

<sub>Body size = 5-hour usage.</sub>
</td>
</tr>
<tr>
<td>

### 04 · 한도에 걸린 시간이 기다려지는 시간으로
🍽 밥 · 🔌 충전 · 💤 캡슐 · 🏋 운동 · 💆 마사지 의자 · ♨ 우주 온천 *(희귀)*<br>
회복법은 매번 랜덤, 머리 위 게이지는 <b>실제 리셋까지 남은 시간</b>. 처음 본 회복법은 📖 도감에 모여요.

> <b>왜?</b> 한도는 피할 수 없으니, 그 시간을 "이번엔 뭐 하나?" 궁금한 시간으로.

<sub>Random recovery styles + a collection to complete.</sub>
</td>
<td><img src="docs/readme/recover.gif" alt="Random recovery"></td>
</tr>
<tr>
<td><img src="docs/readme/orbit.gif" alt="Orbit menu-bar icon"></td>
<td>

### 05 · 일하는 행성만 궤도를 돌아요
메뉴 막대 아이콘에 연결한 에이전트 수만큼 작은 행성이 있어요. 돌면 일하는 중, 반짝이면 방금 끝남. 마우스를 올리면 카드가 떠요.

> <b>왜?</b> 메뉴 막대는 3초 안에 읽혀야 하니까요. 노치 있는 맥북에서도 자리를 적게 써요.

<sub>Only working planets orbit.</sub>
</td>
</tr>
<tr>
<td>

### 06 · 귀여움 때문에 일이 멈추면 안 되니까
훅은 아무것도 출력하지 않고 항상 바로 끝나요 *(측정 0.03초)*. 앱이 꺼져 있어도 에이전트는 평소처럼 일해요.

> <b>왜?</b> 대화창에 글자가 섞이면 토큰이 늘고, 기다리면 흐름이 끊겨요. 설정을 바꿀 땐 먼저 백업하고, [연결 끊기]는 우리가 넣은 줄만 지워요.

<sub>Silent hooks, exit 0, backups first, clean disconnect.</sub>
</td>
<td><img src="docs/readme/safe.gif" alt="Never in the way"></td>
</tr>
</table>

---

## ⚡ 설치 · Install
macOS 13+ · Xcode Command Line Tools (`xcode-select --install`)
```bash
git clone https://github.com/sunnyim228/space-office
cd space-office/app && ./build.sh
open "build/Space Office.app"
```
1. 메뉴 막대 🪐 <b>오른쪽 클릭 → "Claude Code 연결"</b> (Connect Claude Code)
2. 새 Claude Code 세션을 열면 행성이 문으로 출근해요 🚪
3. 행성에 마우스를 올리면 하는 일·근무 시간·사용량 카드

<sub>Ad-hoc signed: if macOS warns on first launch, right-click the app → Open.</sub>

## 🔌 어떻게 연결되나 · How it connects
- <b>연결</b>하면 `~/.claude/settings.json`에 훅 4개(`SessionStart`·`UserPromptSubmit`·`Stop`·`SessionEnd`) → `~/.space-office/bin/hook.sh`. 파일은 <b>먼저 백업</b>하고, <b>연결 끊기</b>는 Space Office가 넣은 줄만 지워요.
- 사용량 %·리셋 시간은 Claude Code 상태 줄 입력의 `rate_limits`(구독 플랜)만 써요. 상태 줄이 비어 있을 때만 추가하고, 이미 쓰고 있다면 스크립트 안에 `printf '%s' "$INPUT" | ~/.space-office/bin/statusline.sh >/dev/null`을 넣으면 돼요.
- 상태 파일은 `~/.space-office/` (`SPACE_OFFICE_HOME`으로 바꿀 수 있어요). 밖으로 보내는 건 없어요.

## 🗺 로드맵 · Roadmap
Gemini CLI (`AfterAgent` 훅) · Codex CLI (`notify`) · 자리 늘리기 · 크게 보기 — [`docs/PRD.md`](docs/PRD.md)

## 📁 Repo
`app/` 메뉴 막대 앱(Swift + WKWebView)·훅·상태 줄 · `docs/` 랜딩·소개 영상·README GIF(`docs/readme/scenes.html` + 녹화기 `docs/intro/record.swift`)·PRD · `prototype/` 첫 시안

## License
아직 정하지 않았어요 — 지금은 모든 권리 보유. · Not decided yet — all rights reserved for now.
