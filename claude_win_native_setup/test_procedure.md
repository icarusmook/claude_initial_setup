# 샌드박스 테스트 절차서

`oneshot_claude_setup` 배치 프로그램의 시뮬레이션 테스트 방법과 체크리스트.

---

## 1. 샌드박스 모드 개요

`sandbox_test.bat` 는 `install.ps1 -DryRun` 을 호출한다.  
DryRun 모드에서 스크립트는 **읽기만** 한다:

- 시스템 상태 감지 (WSL, Node.js, Git, Claude, SSH, MCP 등)
- 각 단계에서 수행될 작업을 `[예정]` 태그로 표시
- 사용자 입력 대기(`Read-Host`)를 자동 건너뜀
- 어떤 파일도 생성/수정/삭제하지 않음
- 어떤 프로그램도 설치하지 않음

실제 설치는 `setup.bat` 로 별도로 진행한다.

---

## 2. 사전 준비

### 테스트 환경 요구사항

| 항목 | 최소 조건 |
|------|-----------|
| OS | Windows 10 / 11 |
| PowerShell | 5.1 이상 (Windows 기본 포함) |
| 실행 위치 | `D:\AI\oneshot_claude_setup\` 폴더 전체 존재 |

### 파일 체크리스트 (테스트 전)

```
D:\AI\oneshot_claude_setup\
├── setup.bat          존재 확인
├── sandbox_test.bat   존재 확인
├── install.ps1        존재 확인  ← 핵심 파일
├── wsl_cleanup.sh     존재 확인  ← WSL 마이그레이션에만 사용
└── README.md          존재 확인
```

탐색기에서 해당 폴더를 열고 5개 파일이 모두 있는지 확인한다.

---

## 3. 샌드박스 실행 방법

### 방법 A: 배치파일 더블클릭 (권장)

```
sandbox_test.bat 더블클릭
→ 한글 안내 화면 확인
→ 아무 키나 눌러 시뮬레이션 시작
→ 출력 결과 검토
→ 아무 키나 눌러 종료
```

### 방법 B: PowerShell에서 직접 실행 (상세 출력 검토용)

```powershell
powershell -ExecutionPolicy Bypass -File "D:\AI\oneshot_claude_setup\install.ps1" -DryRun
```

방법 B는 출력을 스크롤해서 전체를 검토하거나 파일로 저장할 때 유용하다.

### 출력 저장 (선택)

```powershell
powershell -ExecutionPolicy Bypass -File "D:\AI\oneshot_claude_setup\install.ps1" -DryRun 2>&1 |
    Tee-Object -FilePath "$env:USERPROFILE\sandbox_result.txt"
```

---

## 4. 출력 읽는 법

### 감지 섹션

```
── 환경 감지 중...
  WSL...                 설치됨          ← WSL 존재 여부
  Node.js...             v24.16.0        ← 버전 표시
  Git...                 git version ... ← 버전 표시
  Claude Code (Windows)...  없음         ← 미설치
  SSH 키...              github_key      ← 발견된 개인키 이름
  Claude Desktop...      설치됨
  MCP 설정...            filesystem
```

### 모드 표시

```
모드: [클린 설치]          → 처음 설치하는 PC
모드: [WSL → Windows 마이그레이션]  → WSL Claude 제거 후 Windows 설치
모드: [부분 설치 재개]     → 이미 일부 설치된 PC
```

### 각 단계 태그 의미

| 태그 | 의미 |
|------|------|
| `=> 건너뜀` | 이미 완료됨. 실제 설치 시도 없음 |
| `OK` | 현재 정상 상태 확인 |
| `[예정]` | DryRun이므로 표시만 함. 실제 설치 시 수행될 명령 |
| `! 경고` | 주의 필요. 자동 처리 가능하나 확인 권장 |
| `X 오류` | 수동 조치 필요 |

---

## 5. 시나리오별 예상 출력

### 시나리오 1: 클린 설치 (새 PC, 아무것도 없음)

```
감지 결과:
  WSL...                없음
  Node.js...            없음 → 설치 예정
  Git...                없음 → 설치 예정
  Claude Code (Windows)... 없음 → 설치 예정
  SSH 키...             없음 → 생성 예정

모드: [클린 설치]

[1/10] Node.js 설치 확인
    [예정] winget install OpenJS.NodeJS.LTS ...

[2/10] Git 설치 확인
    [예정] winget install Git.Git ...

[3/10] Git 사용자 정보 설정
    [예정] git config --global user.name '이름 입력'
    [예정] git config --global user.email '이메일 입력'

[4/10] Claude Code 설치
    [예정] npm install -g @anthropic-ai/claude-code

[5/10] SSH 키 설정 및 GitHub 연동
    [예정] ssh-keygen -t ed25519 -C "your@email.com" ...
    [예정] ACL 권한 보정
    [예정] SSH config 작성
    [예정] 공개키를 표시하고 GitHub 등록 안내

...
```

**이 시나리오에서 확인할 것:**
- `[예정]` 태그가 Node.js, Git, Claude Code, SSH 키 생성 단계 모두에 표시되는가
- 최종 상태의 `[!!]` 항목이 Node.js, Git, Git 사용자, Claude Code, SSH 키인가

---

### 시나리오 2: WSL 마이그레이션 (WSL에 Claude, Windows에는 없음)

```
감지 결과:
  WSL...                설치됨
  ! 경고: WSL에 Claude Code 발견 → 마이그레이션 모드로 처리합니다
  Claude Code (Windows)... 없음

모드: [WSL → Windows 마이그레이션]

[1/11] WSL Claude Code 정리 및 SSH 키 이관
    [예정] wsl bash "/mnt/d/AI/oneshot_claude_setup/wsl_cleanup.sh"

[2/11] Node.js 설치 확인
    ...
```

**이 시나리오에서 확인할 것:**
- 총 스텝이 11개(WSL 정리 단계 포함)인가
- Step 1이 `WSL Claude Code 정리 및 SSH 키 이관`인가
- `wsl_cleanup.sh` 경로가 실제 파일 위치와 일치하는가

---

### 시나리오 3: 부분 재개 (이 PC의 현재 상태)

```
감지 결과:
  Node.js...            v24.16.0
  Git...                git version 2.54.0.windows.1
  Claude Code (Windows)... 2.1.175
  SSH 키...             github_key
  Claude Desktop...     설치됨
  MCP 설정...           filesystem

모드: [부분 설치 재개]

[1/10] Node.js   → 건너뜀 (이미 설치됨)
[2/10] Git       → 건너뜀 (이미 설치됨)
[3/10] Git 사용자  → [예정] (미설정 상태)
[4/10] Claude Code → 건너뜀 (이미 설치됨)
[5/10] SSH 키    → 건너뜀 (이미 존재, ACL 보정만 예정)
```

**이 시나리오에서 확인할 것:**
- 설치된 항목은 모두 `건너뜀`으로 처리되는가
- Git 사용자 미설정 항목이 `[예정]`으로 표시되는가
- 최종 상태의 Git 사용자가 `[!!] 미설정`인가

---

## 6. 최종 상태 체크리스트

시뮬레이션 마지막에 출력되는 상태 표를 기준으로 검토한다.

```
최종 상태 확인

  [OK] Node.js           v24.x.x
  [OK] Git               git version x.x.x
  [!!] Git 사용자        미설정          ← 실제 설치 시 입력 필요
  [OK] Claude Code       x.x.x
  [OK] SSH 키            1 개 발견
  [OK] Claude Desktop    설치됨
  [OK] MCP 설정 파일     경로 표시
  [!!] GitHub Token      미설정 (선택사항)
```

### 판독 기준

| 표시 | 의미 | 조치 |
|------|------|------|
| `[OK]` | 정상 | 없음 |
| `[!!] ... 미설정` | 설치 시 자동 처리됨 | 없음 (스크립트가 안내) |
| `[!!] ... (선택사항)` | 없어도 됨 | 필요 시 설치 후 추가 |
| `[!!] 재시작 후 확인` | 설치는 됐지만 PATH 미반영 | 터미널 재시작 |

---

## 7. 이상 징후와 대응

### 증상: 스크립트가 즉시 오류로 종료됨

```
At D:\AI\oneshot_claude_setup\install.ps1:85 char:63
Unexpected token ...
```

**원인:** install.ps1 파일의 UTF-8 BOM이 없어 한글이 깨짐  
**해결:** sandbox_test.bat 내 BOM 자동 보정 코드가 처리함.  
직접 해결 시:
```powershell
$f = "D:\AI\oneshot_claude_setup\install.ps1"
$c = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
[IO.File]::WriteAllText($f, $c, [Text.UTF8Encoding]::new($true))
```

---

### 증상: 한글이 깨져서 출력됨 (`?쒖옉`, `ÇÑ±Û` 등)

**원인:** 터미널의 코드 페이지가 UTF-8이 아님  
**해결:**
```
chcp 65001
```
또는 Windows Terminal 사용 (기본적으로 UTF-8).

---

### 증상: `wsl_cleanup.sh 파일이 없습니다` 경고

**원인:** 마이그레이션 모드에서 wsl_cleanup.sh 미존재  
**해결:** `D:\AI\oneshot_claude_setup\wsl_cleanup.sh` 가 있는지 확인.  
없으면 `C:\Users\icaru\setup\01_wsl_cleanup.sh` 를 복사:
```powershell
Copy-Item "C:\Users\icaru\setup\01_wsl_cleanup.sh" "D:\AI\oneshot_claude_setup\wsl_cleanup.sh"
```

---

### 증상: WSL 감지가 안 되거나 클린 모드로 잘못 감지됨

**확인:**
```powershell
wsl --list --verbose
wsl bash -lc "command -v claude"
```
첫 번째 명령이 실패하면 WSL 미설치. 두 번째가 빈 값이면 WSL에 Claude 없음 → 정상.

---

### 증상: `sandbox_test.bat` 에서 한글이 에러로 처리됨

```
'시뮬레이션으로' is not recognized as an internal or external command
'-----+'은(는) 내부 또는 외부 명령 ... 아닙니다.
'wershell.exe'은(는) 내부 또는 외부 명령 ... 아닙니다.
```

**원인 A — echo에 한글 직접 사용**  
`echo 한글` 구문은 cmd.exe 파서가 한글을 명령어로 인식한다.  
→ `echo` 대신 `powershell -NoProfile -Command "Write-Host '한글'"` 방식을 사용한다.

**원인 B — 파일 인코딩 불일치 (핵심)**  
시스템 OEM 코드 페이지에 따라 허용 인코딩이 다르다.

| OEM 코드 페이지 | 배치파일 저장 방식 |
|---|---|
| 65001 (UTF-8) | UTF-8 (BOM 없음) — `Write` 툴 기본값과 일치 |
| 949 (CP949)   | CP949 (ANSI Korean) |

코드 페이지 확인: `cmd /c chcp`  
이 PC의 OEM 코드 페이지: **65001 (UTF-8)**  
→ 배치파일은 UTF-8로 저장해야 하며, CP949로 저장하면 역으로 깨진다.

**원인 C — `[Console]::OutputEncoding` 의 `::` 구문**  
`powershell -Command "[Console]::OutputEncoding=..."` 에서 `::` 가  
cmd.exe 파서에 의해 잘못 해석될 수 있다.  
→ 배치파일 내 `powershell -Command` 문자열에서는 `::` 정적 메서드 호출을 사용하지 않는다.

---

## 8. 실제 설치 전 최종 확인

샌드박스 시뮬레이션을 마친 후 실제 설치(`setup.bat`) 전에 아래를 확인한다.

- [ ] 시뮬레이션 출력에 `X 오류` 태그가 없는가
- [ ] 감지된 모드(클린/마이그레이션/재개)가 내 상황과 맞는가
- [ ] WSL 마이그레이션 모드라면, 이전에 WSL에서 사용하던 SSH 키가 GitHub에 등록된 상태인가
- [ ] Anthropic Claude 구독 계정이 준비됐는가 (로그인 단계에서 필요)
- [ ] GitHub Personal Access Token이 준비됐는가 (GitHub MCP를 설정하는 경우)
- [ ] 인터넷 연결 상태가 양호한가

모두 확인됐으면:

```
setup.bat 우클릭 → 관리자 권한으로 실행
```

---

*작성일: 2026-06-13 | 대상: oneshot_claude_setup v1.0*
