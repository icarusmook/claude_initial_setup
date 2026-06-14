# 1_windows_setup.bat 시뮬레이션 테스트 가이드

이 폴더(`_test\`)는 **실제 시스템을 전혀 건드리지 않고** `1_windows_setup.bat`을
"처음 세팅하는 PC"처럼 시뮬레이션하여 테스트하는 도구 모음입니다.

## 동작 원리

배치 파일이 호출하는 외부 명령(`wsl`, `reg`, `fltMC`, `powershell`, `ubuntu`)을
가짜(mock) 실행 파일로 바꿔치기합니다.

- `mocks\` 폴더의 `wsl.exe`, `reg.exe` 등은 전부 같은 C# 스텁(`mockstub.cs`)의 복사본
- `runner.bat`이 `mocks\` 폴더를 PATH 맨 앞에 끼워넣고 배치를 실행
- mock은 자기 파일명과 `MOCK_*` 환경변수를 보고 시나리오에 맞는 응답을 돌려줌
- 레지스트리 쓰기, WSL 설치 등 실제 변경은 전부 가로채서 **기록만** 남김

> mock이 반드시 `.exe`여야 하는 이유: 배치에서 다른 `.bat`을 `call` 없이 부르면
> 제어가 넘어가 버려 원래 스크립트로 돌아오지 않습니다.

## 폴더 구성

| 파일/폴더 | 설명 |
|-----------|------|
| `runner.bat` | 시나리오 러너. `runner.bat S1` 형식으로 실행 |
| `mocks\` | 가짜 wsl/reg/fltMC/powershell/ubuntu 실행 파일 |
| `mockstub.cs` | mock의 C# 소스 (수정 시 재컴파일 필요) |
| `sandbox\` | 테스트 대상 배치 파일 사본 (원본은 그대로 보존) |
| `in_S*.txt`, `in_P*.txt` | 시나리오별 자동 입력 파일 |
| `calls_S*.log` | 실행 후 mock이 받은 호출 기록 (검증 증거) |
| `sandbox\claude_setup_log.txt` | 배치 자체가 남기는 로그 |

## 시나리오 목록

| 시나리오 | 시뮬레이션 상황 | 기대 결과 |
|----------|----------------|-----------|
| `S1` | 완전 새 PC — WSL 없음 | 레지스트리 2건 설정 → WSL 설치 → 재부팅 안내 종료 |
| `S2` | WSL은 있고 Ubuntu 없음 | Ubuntu 설치 안내 → `wsl --install -d Ubuntu` → 종료 |
| `S3` | Ubuntu에 root 계정만 존재 | 계정 생성 안내 → 기본 사용자 변경 → terminate → 계속 |
| `S4` | 일반 계정 존재 (유지 선택) | 마운트 설정 → 스크립트 복사/실행 → 전체 완료 |
| `S5` | 관리자 권한 없이 실행 | STEP 0에서 에러 + exit 1 |
| `S6` | wsl.conf 이미 설정된 PC | 마운트 단계 SKIP 후 완료 |

## 실행 방법

### 방법 1 — Windows에서 직접 (권장)

`cmd` 창을 열고:

```bat
cd /d D:\AI\__claude_initial_setup\_test

:: 자동 입력으로 실행 (입력 파일이 대신 답함)
runner.bat S1 < in_S1.txt

:: 또는 직접 입력하며 실행 (프롬프트에 내가 답함)
runner.bat S4
```

관리자 권한이 필요 없습니다 — `fltMC`도 mock이라 항상 통과합니다(S5 제외).

### 방법 2 — WSL(bash)에서

```bash
cd /mnt/d/AI/__claude_initial_setup/_test
cmd.exe /c "runner.bat S1 < in_S1.txt"
```

> 주의: WSL에서 `printf ... | cmd.exe` 파이프로 입력을 넣으면 `set /p`가
> 버퍼 전체를 한 번에 삼켜서 오동작합니다. 반드시 `< 파일` 리다이렉트를 쓰세요.

## 결과 확인

1. **화면 출력** — 각 STEP의 [OK]/[SKIP]/[ERROR] 분기가 기대와 맞는지
2. **호출 기록** — `type calls_S1.log` : 배치가 실제로 어떤 명령을 어떤 인자로
   호출했는지 (예: `reg add`, `wsl --install`, `wsl --terminate Ubuntu`)
3. **배치 로그** — `sandbox\claude_setup_log.txt` 가 sandbox 폴더에 생성됐는지
   (C:\ 로 빠지면 로그 폴백 버그 재발)

## 원본 배치를 수정한 뒤 다시 테스트할 때

sandbox는 사본이므로 **수정한 원본을 다시 복사**해야 합니다:

```bat
copy /y D:\AI\__claude_initial_setup\1_windows_setup.bat D:\AI\__claude_initial_setup\_test\sandbox\
```

WSL에서 편집했다면 CRLF 변환도 필수:

```bash
python3 -c "
p='/mnt/d/AI/__claude_initial_setup/1_windows_setup.bat'
d=open(p,'rb').read().replace(b'\r\n',b'\n').replace(b'\n',b'\r\n')
open(p,'wb').write(d)"
```

## 입력 파일(in_*.txt) 작성 규칙

리다이렉트된 stdin에서 배치의 입력 소비 규칙:

- `set /p 변수=` → **한 줄** 소비 (CRLF 줄바꿈 필수)
- `pause` → **정확히 1글자** 소비 (남은 글자는 다음 소비자에게 넘어감)

예: S3 입력 `in_S3.txt` 의 구조

```
(빈 줄)      ← "Ready to start?" Enter
testuser     ← 생성할 사용자명
ZZZZ         ← pause 4회가 Z를 하나씩 소비
```

## 3_mcp_setup.bat 테스트 (runner_mcp.bat)

MCP 설정 배치도 같은 방식으로 테스트합니다. 추가 격리 장치:

- `APPDATA`를 `_test\fake_appdata`로 돌려서 **실제 Claude 설정 파일을 보호**
- `taskkill` mock으로 **실행 중인 Claude Desktop이 죽지 않게** 차단
- `net`(관리자 확인), `timeout` mock 추가

```bat
cd /d D:\AI\__claude_initial_setup\_test
runner_mcp.bat M2 < in_M2.txt
```

| 시나리오 | 시뮬레이션 상황 | 기대 결과 |
|----------|----------------|-----------|
| `M1` | 관리자 권한 없음 | 에러 + exit 1 |
| `M2` | Claude 있음, 설정 파일 없음 | 새 config 생성 → 완료 |
| `M3` | MCP 이미 설정됨 (n 응답) | 현 설정 유지 + exit 0 |
| `M4` | preferences 있는 config (y 응답) | 백업 → PowerShell 병합 → 완료 |
| `M5 0` | Claude 미설치, 설치 안 함 | 재확인 실패 → exit 1 |
| `M5 1` | Claude 미설치, 대기 중 설치됨 | 재확인 성공 → 완료 |

- M4/M3는 실행 전에 `fake_appdata\Claude\claude_desktop_config.json` fixture를
  만들어야 합니다 (mcpServers / preferences 포함 여부로 분기 결정).
- M2 실행 후 `fake_appdata\Claude\claude_desktop_config.json`이 유효한 JSON인지,
  args에 `^&^&`가 아닌 `&&`가 들어갔는지 확인하세요.
- M5는 `start https://claude.ai/download` 줄이 **진짜 브라우저를 열기 때문에**,
  sandbox 사본에서 해당 줄을 echo로 바꿔치기한 뒤 실행하고 끝나면 복원하세요.
- STEP 4의 PowerShell JSON 병합은 mock에 가로채이므로, 병합 로직 자체는
  fixture 파일을 대상으로 실제 powershell.exe 명령을 직접 실행해 검증합니다.

## 2_ubuntu_setup.sh 테스트 (runner_sh.sh)

Ubuntu 안에서 도는 bash 스크립트는 WSL에서 **직접** 테스트합니다 (cmd 불필요).
격리 장치:

- **가짜 HOME** (`home_U*`) — `.bashrc`, `.gitconfig`, `~/.ssh`, `~/AI` 등
  실제 홈 디렉터리를 절대 건드리지 않음
- **통제된 PATH** — `scen_bin_U*`(mock) + `safe_bin`(핵심 유틸 심볼릭 링크)만.
  실제 PC에 설치된 node/claude/gh가 점검에 잡히지 않도록 PATH를 통째로 교체
- **설치 상태 변화 시뮬레이션** — "미설치"는 명령이 PATH에 없는 상태이고,
  mock `apt`/`nvm`/`npm`이 설치 시점에 mock 실행 파일을 `scen_bin`에 생성함
  (예: `npm install -g @anthropic-ai/claude-code` → `claude` mock 생성)
- 네트워크 호출 전부 mock: `curl`(nvm 설치 스크립트), `gh auth login`,
  `ssh -T git@github.com`

```bash
cd /mnt/d/AI/__claude_initial_setup/_test
bash runner_sh.sh U1 < in_U1.txt
```

| 시나리오 | 시뮬레이션 상황 | 기대 결과 |
|----------|----------------|-----------|
| `U1` | 완전 새 Ubuntu (아무것도 없음) | 전체 설치 경로 + Git 설정 + 로그인 + 토큰 + SSH 키 생성 |
| `U2` | 전부 설치됨 (토큰: 환경변수) | 13단계 전부 SKIP |
| `U2b` | 전부 설치됨 (토큰: .bashrc에만) | `source ~/.bashrc` 재로드 로직 검증용 프로브 |
| `U3` | 첫 질문에서 n (취소) | "취소했습니다" + exit 0 |

- mock 소스는 `sh_mocks/`에 있고, 시나리오 실행 시마다 `scen_bin_U*`가
  새로 구성됩니다 (수정 후 재컴파일 불필요 — bash 스크립트라 바로 반영).
- 입력 파일 규칙: bash `read`는 한 줄씩 정확히 소비하므로 cmd처럼 pause
  글자 수를 셀 필요 없음. 프롬프트 순서대로 한 줄씩 쓰면 됩니다.
  - `in_U1.txt` 예: 빈 줄(계속 Y) → 이름 → 이메일 → 빈 줄(로그인 시작)
    → 토큰 → `y`(SSH 생성) → 빈 줄(등록 완료)
- 검증 포인트: 화면의 ✅/⏭️ 분기, `calls_U*.log`의 mock 호출 기록,
  `home_U*/` 안에 생성된 `.gitconfig`/`.bashrc`/`.ssh` 내용
- U2b는 실제 Ubuntu `.bashrc` 상단의 비대화형 가드(`case $- in ... return`)를
  fixture로 재현합니다 — 스크립트의 `source ~/.bashrc`가 토큰을 실제로
  다시 읽어오는지 확인하는 용도입니다.

## 시나리오 추가/수정

1. `runner.bat` 에 `if /i "%1"=="S7" ( ... )` 블록 추가, `MOCK_*` 변수 설정:
   - `MOCK_WSL_OK` : `wsl -l -v` 종료코드 (0=설치됨, 1=없음)
   - `MOCK_UBUNTU` : `FOUND` / `NOTFOUND`
   - `MOCK_WSLUSER` : `wsl -e whoami` 결과 (빈 값=실패)
   - `MOCK_WSLCONF` : wsl.conf metadata 검사 종료코드 (0=설정됨, 1=미설정)
   - `MOCK_CLAUDE` : 1=Claude Desktop 설치됨, 0=없음
   - `MOCK_ADMIN_FAIL` : 1=관리자 아님
2. 입력 파일 `in_S7.txt` 작성 (위 소비 규칙 참고)
3. mock 동작 자체를 바꾸려면 `mockstub.cs` 수정 후 재컴파일:

```bat
cd /d D:\AI\__claude_initial_setup\_test
C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /out:mockstub.exe mockstub.cs
for %f in (wsl reg fltMC powershell ubuntu net taskkill timeout) do copy /y mockstub.exe mocks\%f.exe
```

MCP 테스트용 `MOCK_*` 변수 (runner_mcp.bat):
   - `MOCK_CLAUDE` : 1=Claude Desktop 설치됨, 0=없음
   - `MOCK_CLAUDE_AFTER` : 1이면 첫 확인은 미설치, 두 번째부터 설치됨
     (대기 중 설치 시뮬레이션, 상태는 `state_*.tmp` 파일로 추적)
   - `MOCK_ADMIN_FAIL` : 1=관리자 아님 (`net session` 실패)

## 주의사항

- `MOCK_CLAUDE=0` 인 시나리오에서 STEP 8에 도달하면 `start https://claude.ai/download`
  가 **진짜 브라우저를 엽니다** (start는 cmd 내장이라 mock 불가). 그래서 S2~S6은
  모두 `MOCK_CLAUDE=1` 로 설정되어 있습니다.
- 이 테스트는 분기 로직 검증용입니다. 실제 `wsl --install` 의 거동(재부팅, OOBE
  타이밍)은 검증할 수 없습니다 — 그 부분은 Hyper-V VM에서만 가능합니다.

## 이 도구로 잡은 버그 (2026-06-10)

1. **로그 C:\ 폴백 오판** — `set /p` 빈 입력의 errorlevel=1이 로그 쓰기 검사에
   잘못 전파 → `||` 방식으로 수정
2. **NOTFOUND가 FOUND로 매칭** — `findstr "FOUND"` 부분 매칭으로 Ubuntu 미설치를
   설치됨으로 오판 → `findstr /i /b /c:"FOUND"` 로 수정

상세 내역은 `..\history.md` 5단계 참고.
