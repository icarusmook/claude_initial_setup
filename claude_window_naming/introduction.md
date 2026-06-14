# setup-claude-title.bat — 설명 및 사용법

## 목적

CMD(명령 프롬프트)에서 `claude` 명령을 실행할 때 **Windows Terminal 탭 제목에 현재 폴더명이 자동 표시**되도록 설정하는 설치 스크립트입니다.

- Claude가 응답을 완료할 때마다 탭 제목이 `Claude Code - 폴더명` 형식으로 갱신됩니다.
- 폴더명이 40자를 초과하면 탭 제목이 자동으로 스크롤됩니다.
- 여러 창을 동시에 열어도 각 창이 독립적으로 동작합니다.

---

## 사전 조건

| 조건 | 확인 방법 |
|------|-----------|
| Windows Terminal 설치 | 시작 메뉴에서 "Windows Terminal" 검색 |
| Node.js / npm 설치 | `node -v` |
| Claude Code 설치 | `npm install -g @anthropic-ai/claude-code` |

---

## 사용법

### 설치

1. `setup-claude-title.bat` 파일을 **더블클릭** 하거나, CMD에서 실행합니다.
2. 아래 5단계가 순서대로 진행됩니다.

```
[1/5] %USERPROFILE%\bin 디렉토리 생성
[2/5] claude.exe 위치 자동 탐색
[3/5] 스크립트 4개 생성
[4/5] ~/.claude/settings.json 업데이트
[5/5] Windows Terminal suppressApplicationTitle 제거
```

3. `%USERPROFILE%\bin` 이 PATH에 없으면 자동 추가 여부를 물어봅니다. `y` 입력 시 즉시 추가됩니다.
4. **Claude Code를 재시작**하면 적용됩니다.

### 재설치 / 업데이트

스크립트를 다시 실행하면 기존 파일을 덮어씁니다. 언제든 재실행해도 안전합니다.

---

## 설치 후 생성되는 파일

| 파일 | 역할 |
|------|------|
| `%USERPROFILE%\bin\claude.bat` | `claude` 명령의 진입점. 세션 ID 생성, 탭 제목 초기 설정, watcher 시작 |
| `%USERPROFILE%\bin\claude-title-watcher.ps1` | 백그라운드 감시 프로세스. 1초마다 요청 파일을 확인하고 탭 제목 갱신 |
| `%USERPROFILE%\bin\set-claude-title.ps1` | Claude Code `SessionStart` hook에서 호출. 폴더 경로를 요청 파일에 기록 |
| `%USERPROFILE%\bin\set-claude-title-immediate.ps1` | Claude Code `Stop` hook에서 호출. 응답 완료 시마다 폴더 경로 기록 |

설정 파일도 아래 두 곳이 수정됩니다.

| 파일 | 변경 내용 |
|------|-----------|
| `%USERPROFILE%\.claude\settings.json` | `SessionStart` / `Stop` hook 추가 (기존 설정 보존) |
| Windows Terminal `settings.json` | `suppressApplicationTitle: true` 제거 |

---

## 동작 흐름

```
사용자: CMD에서 claude 입력
  │
  ├─ claude.bat 실행
  │    ├─ 세션 고유 ID 생성 (RANDOM×2)
  │    ├─ title 명령으로 탭 제목을 현재 전체 경로로 즉시 설정
  │    ├─ claude-title-watcher.ps1 을 백그라운드로 시작
  │    └─ claude.exe 실행
  │
Claude 응답 완료 시 (Stop hook):
  │
  ├─ set-claude-title-immediate.ps1 실행
  │    └─ 현재 폴더 경로를 .claude-title-req-[ID] 파일에 기록
  │
  └─ watcher (1초 폴링):
       ├─ 요청 파일 발견
       ├─ 2초 대기 (TUI 초기화 완료 대기)
       └─ [Console]::Title = 폴더명 → 탭 제목 갱신

claude 종료:
  └─ claude.bat이 .claude-title-stop-[ID] 파일 생성 → watcher 종료
```

---

## 범용 설계 포인트

다른 컴퓨터에서도 그대로 실행할 수 있도록 아래 사항을 자동으로 처리합니다.

| 항목 | 처리 방법 |
|------|-----------|
| 사용자 홈 경로 | 하드코딩 없이 `%USERPROFILE%` / `$env:USERPROFILE` 사용 |
| claude.exe 경로 | `%APPDATA%\npm` → `%LOCALAPPDATA%\npm` → `where.exe` 순으로 탐색 |
| Windows Terminal 경로 | Store판 / Preview판 / 비Store판 3곳 동시 탐색 |
| PATH 등록 | 미등록 시 자동 추가 여부 확인 |
| 기존 Claude Code 설정 | `settings.json`의 기존 항목 보존, hooks만 덮어씀 |

---

## 문제 해결

### 탭 제목이 바뀌지 않을 때

로그 파일로 어느 단계에서 막혔는지 확인합니다.

```cmd
type %USERPROFILE%\.claude-title-watcher.log
```

| 로그 상태 | 원인 | 조치 |
|-----------|------|------|
| 파일 없음 | watcher가 시작되지 않음 | `%USERPROFILE%\bin` 이 PATH에 있는지 확인, claude.bat 경유로 실행 중인지 확인 |
| `Watcher started` 만 있음 | Stop hook이 req 파일을 쓰지 못함 | `settings.json` hook 설정 확인 |
| `Found req` 까지 있음 | `[Console]::Title` 실패 또는 TUI가 덮어씀 | watcher의 `Start-Sleep 2` 를 `Start-Sleep 3` 으로 늘림 |
| `Title set to` 까지 있음 | Windows Terminal이 제목 변경을 차단 | WT settings.json에서 `suppressApplicationTitle: true` 수동 제거 |

### claude 명령을 찾을 수 없을 때

`%USERPROFILE%\bin` 이 PATH에 등록되어 있는지 확인합니다.

```cmd
echo %PATH%
```

없으면 [시스템 속성] > [고급] > [환경 변수] > 사용자 PATH에 `%USERPROFILE%\bin` 을 추가합니다.

---

## bat 파일 구조 설명

이 bat 파일은 **CMD와 PowerShell을 동시에 처리하는 폴리글랏(Polyglot) 구조**로 작성되어 있습니다.

```
1행: @echo off              ← CMD 에코 끄기
2행: powershell ... iex ... ← bat 파일 자신을 읽어 ##PS## ~ ##END## 구간 추출 후 실행
3행: exit /b                ← CMD 종료 (아래 PS 코드로 진입 안 함)
4행: ##PS##                 ← PowerShell 코드 시작 마커
...  PowerShell 코드
N행: ##END##                ← PowerShell 코드 끝 마커
```

CMD는 3행에서 종료되므로 PS 코드 영역을 직접 해석하지 않습니다.
PowerShell은 파일 전체를 텍스트로 읽어 마커 사이 구간만 추출해서 실행합니다.
이 구조 덕분에 특수문자 이스케이프 없이 PowerShell 코드를 그대로 작성할 수 있습니다.
