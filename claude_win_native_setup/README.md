# Claude Code Windows Native 통합 설치 관리자

Claude Code를 Windows Native 환경에 자동으로 설치·설정하는 통합 스크립트입니다.  
**처음 설치하는 경우**와 **WSL에서 Windows로 전환하는 경우** 모두 지원합니다.

---

## 파일 구성

```
oneshot_claude_setup\
├── setup.bat          ← 실제 설치 실행 (여기서 시작)
├── sandbox_test.bat   ← 시뮬레이션 (설치 없이 미리 확인)
├── install.ps1        ← 메인 설치 스크립트 (자동 실행됨)
├── wsl_cleanup.sh     ← WSL 정리 스크립트 (마이그레이션 시 자동 호출)
└── README.md          ← 이 파일
```

---

## 빠른 시작

### 내 상황은?

| 상황 | 선택 |
|------|------|
| Claude Code를 처음 설치한다 | [A] 클린 설치 |
| WSL(Ubuntu)에 설치했고 Windows로 전환하고 싶다 | [B] WSL 마이그레이션 |
| 이미 일부 설치했고 나머지를 설정하고 싶다 | [C] 부분 재개 |

**어떤 경우든 `setup.bat` 하나만 실행하면 자동으로 감지합니다.**

---

## 사용 방법

### 1단계: 샌드박스 시뮬레이션 (권장 - 먼저 확인)

```
sandbox_test.bat 더블클릭
```

> 어떤 파일도 설치되거나 변경되지 않습니다.  
> 현재 시스템 상태와 수행될 작업을 미리 확인할 수 있습니다.

### 2단계: 실제 설치

```
setup.bat 우클릭 → "관리자 권한으로 실행"
```

> 또는 더블클릭하면 UAC 창에서 자동으로 권한 상승을 요청합니다.

---

## 설치 과정 상세 안내

### 자동으로 처리되는 항목

| 항목 | 설명 |
|------|------|
| 환경 감지 | WSL Claude, Windows Claude, Node.js, Git, SSH 키 자동 감지 |
| Node.js 설치 | winget으로 LTS 버전 설치 (없는 경우만) |
| Git 설치 | winget으로 설치 (없는 경우만) |
| Git 사용자 설정 | user.name, user.email 설정 (없는 경우만) |
| Claude Code 설치 | npm install -g @anthropic-ai/claude-code |
| SSH 키 생성 | ed25519 키 생성 (없는 경우만) |
| SSH ACL 보정 | Windows OpenSSH용 파일 권한 자동 수정 |
| SSH config 작성 | GitHub 연결 설정 자동 추가 |
| 프로젝트 폴더 생성 | %USERPROFILE%\AI\projects |
| MCP Filesystem 설정 | claude_desktop_config.json 자동 작성 |

### 사용자가 직접 해야 하는 항목 (스크립트가 안내)

| 항목 | 설명 |
|------|------|
| GitHub 공개키 등록 | 생성된 SSH 공개키를 github.com에 붙여넣기 |
| Claude Code 로그인 | 브라우저로 Anthropic 계정 인증 |
| Claude Desktop 설치 | claude.ai/download 에서 공식 버전 다운로드 |
| GitHub MCP 토큰 입력 | 선택 사항 - Personal Access Token 발급 후 입력 |

> 각 단계에서 구체적인 방법을 화면에 안내하며 Enter 키를 누를 때까지 기다립니다.

---

## WSL에서 Windows로 마이그레이션하는 경우

스크립트가 WSL의 Claude Code를 자동으로 감지하면:

1. WSL에서 SSH 키를 Windows로 복사
2. WSL의 Claude Code/Codex 제거
3. Windows에 Node.js, Git, Claude Code 설치
4. SSH 키 권한(ACL) 자동 보정
5. GitHub SSH 연결 테스트

> WSL에 있던 SSH 키는 그대로 GitHub에서 동작합니다.

---

## 설치 후 확인 방법

새 터미널(PowerShell 또는 Windows Terminal)에서:

```powershell
# Claude Code 실행 확인
claude --version

# GitHub SSH 연결 확인 (Hi 아이디! 메시지가 나오면 성공)
ssh -T git@github.com

# Git 사용자 확인
git config --global --list

# MCP 서버 목록 확인 (Claude Code 내에서)
claude mcp list
```

Claude Desktop:
- 트레이 아이콘 우클릭 → Quit → 다시 실행
- Settings → Developer → filesystem: **running** (파란색) 확인

---

## 샌드박스 시뮬레이션 모드 사용법

실제 설치 전에 `sandbox_test.bat` 를 실행하면:

```
현재 시스템 상태:
    WSL...                 설치됨
    Node.js...             v22.14.0
    Git...                 git version 2.49.0.windows.1
    Claude Code (Windows)... 없음
    SSH 키...              없음
    Claude Desktop...      없음
    MCP 설정...            없음

모드: [클린 설치] 처음부터 새로 설치합니다

[예정] npm install -g @anthropic-ai/claude-code
[예정] ssh-keygen -t ed25519 -C "your@email.com" ...
[예정] claude_desktop_config.json 에 filesystem MCP 추가
...
```

이렇게 수행될 작업을 미리 볼 수 있고, 문제가 없으면 `setup.bat` 로 실제 설치합니다.

---

## 자주 발생하는 문제

### Node.js 설치 후 'node' 명령어를 찾지 못함

터미널을 완전히 닫고 새로 열어야 PATH가 적용됩니다.

### SSH "Permissions are too open" 오류

```powershell
icacls $env:USERPROFILE\.ssh\github_key /inheritance:r /grant:r "$($env:USERNAME):(F)"
```

또는 `setup.bat` 를 다시 실행하면 ACL 보정 단계를 자동으로 수행합니다.

### "스크립트를 실행할 수 없습니다" (PowerShell 실행 정책)

`setup.bat` 런처를 사용하면 자동으로 우회합니다.  
직접 실행 시: `powershell -ExecutionPolicy Bypass -File install.ps1`

### WSL에서 `\r: command not found` 오류 (wsl_cleanup.sh)

Windows 편집기로 수정하면 줄바꿈이 CRLF로 바뀝니다. WSL에서 복구:
```bash
sed -i 's/\r$//' /mnt/d/AI/oneshot_claude_setup/wsl_cleanup.sh
```

### Claude Desktop MCP가 running이 안 됨

1. Claude Desktop을 트레이에서 완전히 종료 (Quit)
2. 다시 실행
3. Settings → Developer → filesystem 상태 확인
4. 여전히 안 되면: `%APPDATA%\Claude\claude_desktop_config.json` 내용 확인

---

## 설치되는 구성 요소

```
Node.js LTS          npm 패키지 실행 환경
Git for Windows      버전 관리 도구
Claude Code          Anthropic CLI (npm 전역 설치)
SSH 키 (ed25519)     GitHub 인증용 키 쌍
MCP Filesystem       Claude Desktop의 로컬 파일 접근 서버
MCP GitHub (선택)    Claude Desktop의 GitHub 저장소 접근 서버
```

---

## 전제 조건

- Windows 10 / 11 (OpenSSH 클라이언트 기본 포함)
- winget (Windows 11 기본 포함, Windows 10은 앱 업데이트 필요)
- Anthropic Claude 구독 계정 (claude.ai)
- GitHub 계정 (SSH 연동 사용 시)

> Node.js가 이미 설치된 경우 관리자 권한 없이도 실행 가능합니다.

---

*작성일: 2026-06-13 | 환경: Windows 11 + Claude Code (Windows Native)*
