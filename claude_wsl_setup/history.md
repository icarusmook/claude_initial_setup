# 1_windows_setup.bat 작업 히스토리

**작업일**: 2026-06-10  
**대상 파일**: `1_windows_setup.bat`  
**GitHub**: https://github.com/icarusmook/learning_claude

---

## 전체 작업 흐름

### 1단계 - 초기 Push
- `D:\AI\__claude_initial_setup\` 폴더 내 파일 전체를 GitHub에 최초 커밋/푸시

---

### 2단계 - Step 5 WSL 계정 감지 기능 추가

**요청**: WSL에 이미 등록된 계정이 있는지 확인하고, 있으면 다른 계정으로 변경할지 물어보는 기능 추가

**구현 내용**:
- `wsl -e whoami`로 현재 기본 사용자 감지
- root 계정이면 → 새 계정 생성 안내
- 일반 계정이면 → 변경 여부 질문
- 새 계정 입력 시 Ubuntu 열어서 `sudo adduser` 안내
- `wsl --manage Ubuntu --set-default-user` 로 기본 사용자 변경

---

### 3단계 - 버그 수정 (다수)

#### 3-1. `for /f` 이중 따옴표 충돌
- **증상**: `for /f "delims=" %%u in ('wsl bash -c "whoami"')` 실행 시 CMD 파서 오류
- **원인**: for/f 명령 문자열 안에 이중 따옴표가 들어가면 CMD가 따옴표 쌍을 잘못 인식
- **수정**: temp 파일 방식으로 교체 (`wsl -e whoami > "%TMPUSER%"` + `set /p WSL_USER=<"%TMPUSER%"`)

#### 3-2. `wsl bash -c` → `wsl -e bash -c`
- **원인**: `wsl bash`는 bash를 Ubuntu에서 실행하지 않고 PATH에서 찾음
- **수정**: 모든 `wsl bash -c` → `wsl -e bash -c` 통일

#### 3-3. `wsl --status` 비신뢰
- **원인**: 일부 Windows 버전에서 `wsl --status` 종료코드 불안정
- **수정**: `wsl -l -v >nul 2>&1` 로 교체

#### 3-4. `echo ->` 가 CMD 리다이렉트로 처리됨
- **증상**: `echo -> Type...` 실행 시 "Type..." 이라는 이름의 파일이 생성됨
- **원인**: CMD는 echo 문자열 안의 `>` 도 리다이렉트로 처리
- **수정**: `->` 기호 제거, 일반 텍스트 안내로 교체

#### 3-5. LF 줄 끝 문제 (WSL 편집 후 반복 발생)
- **증상**: WSL에서 편집하면 CRLF → LF로 변환되어 일부 Windows 환경에서 배치 파일이 오작동
- **수정**: 편집 후 매번 Python3 스크립트로 CRLF 재변환
  ```python
  data.replace(b'\r\n', b'\n').replace(b'\n', b'\r\n')
  ```

#### 3-6. `echo` 안의 한글 문자 인코딩 오류
- **원인**: 비한국어 코드페이지 환경에서 UTF-8 한글 바이트가 깨짐
- **수정**: 한글 예시 문자 제거, 영문으로만 작성

#### 3-7. `wsl -d Ubuntu echo ok` 가 OOBE 우회
- **증상**: Step 4에서 Ubuntu 설치 확인용으로 `wsl -d Ubuntu echo ok` 실행 시, 방금 설치된 Ubuntu의 초기 사용자 설정(OOBE)이 강제 스킵되어 root 계정만 남음
- **원인**: 비대화형 명령 실행 시 OOBE를 자동으로 건너뜀
- **수정**: Ubuntu 내부 명령 실행 없이 PowerShell `wsl --list --all` 로 설치 여부만 확인

#### 3-8. Step 5 중첩 if/else 블록에서 창이 꺼지는 문제

> **재질문 발생**: 처음 수정 후에도 창이 꺼지는 증상이 계속되어 재분석 요청

- **원인 1**: CMD는 if/else 블록 전체를 한 번에 파싱함. 5단계 중첩 블록 안에 `set /p` 가 있으면 입력 수신 전에 블록 닫힘 처리가 먼저 일어남
- **원인 2**: 닫는 괄호 `)` 가 블록을 닫아버려 이후 코드가 실행되지 않음
- **수정**: Step 5 전체를 `goto` 레이블 기반으로 재작성 (`:S5_ROOT`, `:S5_CHANGE`, `:S5_OPEN_UBUNTU`, `:S5_MOUNT`) — `set /p` 를 모두 최상위 레벨에서 실행

#### 3-9. `2>/dev/null` 을 CMD 이중 따옴표 안에 사용
- **원인**: CMD는 `"..."` 안에서도 `>` 를 리다이렉트로 처리
- **수정**: bash 문자열에서 `>` 제거, 리다이렉트는 CMD 레벨(`>nul 2>&1`)에서만 처리

#### 3-10. `echo '[automount]'` 가 bash glob 패턴으로 처리됨
- **원인**: bash에서 `[automount]` 는 a, u, t, o, m, n 중 하나와 매칭되는 glob 패턴
- **수정**: `echo '[automount]'` — 작은따옴표로 감싸서 literal 처리

---

### 4단계 - 추가 개선 요청

#### 4-1. 폴더명 커스텀 가능하도록 변경
- **요청**: `BEFORE YOU START` 섹션에 `C:\claude_setup\` 가 하드코딩되어 있어 다른 폴더를 사용할 수 없음
- **수정**: 고정 추천 폴더 제거, 여러 예시(`C:\claude_setup\`, `C:\tools\claude\`, `D:\dev\claude_setup\`) 제시로 변경
- **참고**: 파일 참조는 이미 `%~dp0` 로 처리되므로 어느 폴더에서 실행해도 동작

#### 4-2. `sudo adduser` 기존 계정 처리
- **요청**: Ubuntu 실행 후 `sudo adduser 계정명` 입력 시 이미 존재하는 계정이면 기존 계정의 패스워드를 요구하는 문제
- **수정 (1차)**: `:S5_OPEN_UBUNTU` 안내 문구를 두 가지 케이스로 분리
  - 신규 계정: `sudo adduser USERNAME`
  - 기존 계정 (비밀번호만 설정): `sudo passwd USERNAME`
  - 공통: `sudo usermod -aG sudo USERNAME`

#### 4-3. `[sudo] password for 다른계정` 프롬프트 문제

> **재질문 발생**: 4-2 수정 후에도 다른 계정명이 sudo 프롬프트에 나타남

- **원인 분석**: `wsl --manage Ubuntu --set-default-user NEW_USER` 는 설정(레지스트리)을 변경하지만 **메모리에 살아있는 WSL 세션은 계속 이전 사용자로 실행됨**. 이후 `wsl -e bash`가 기존 세션에 붙으므로 새 기본 사용자가 적용되지 않음
- **수정**: 기본 사용자 변경 직후, `:S5_MOUNT` 진입 전에 `wsl --terminate Ubuntu` 추가
  - WSL 인스턴스를 강제 종료 → 이후 `wsl -e bash` 호출 시 새 세션이 열리며 새 기본 사용자 적용

---

## 재질문 / 반복 요청 정리

| 횟수 | 항목 | 이유 |
|------|------|------|
| 2회 | 배치 파일 실행 중 창이 꺼지는 문제 | 1차 수정 후에도 동일 증상 → 중첩 블록의 CMD 파싱 문제로 재분석, goto 방식으로 재작성 |
| 2회 | sudo 계정 프롬프트 문제 | 1차 수정(안내 문구 수정)으로 해결 안 됨 → 실제 원인(WSL 세션 미종료)을 재분석하여 `wsl --terminate` 추가 |

---

### 5단계 - Mock 기반 시뮬레이션 테스트 (2026-06-10)

**방법**: `_test\` 폴더에 가짜 `wsl.exe`/`reg.exe`/`fltMC.exe`/`powershell.exe`(C# 스텁, csc.exe로 컴파일)를 만들어 PATH 앞에 끼워넣고, "새 PC / Ubuntu 없음 / root만 있음 / 일반 계정 / 비관리자" 시나리오를 환경변수로 시뮬레이션. 실제 시스템 변경 없이 전체 분기 검증.

- 실행: `cmd /c "_test\runner.bat S1 < _test\in_S1.txt"` (S1~S6)
- 모든 mock 호출은 `_test\calls_*.log`에 기록됨

#### 5-1. 로그 파일이 항상 C:\로 폴백되는 버그 (발견/수정)
- **증상**: 로그가 스크립트 폴더가 아닌 `C:\claude_setup_log.txt`에 생성됨
- **원인**: `set /p READY=`에서 사용자가 빈 줄로 Enter만 치면 errorlevel=1이 되는데, `echo > "%LOG%"`는 성공해도 errorlevel을 초기화하지 않음 → 직후의 `if %errorLevel% neq 0`이 이전 값을 읽고 폴백 발동
- **수정**: `(echo ... > "%LOG%") 2>nul || ( 폴백 )` 으로 교체 — `||`는 실제 명령 실패 시에만 발동

#### 5-2. STEP 4에서 "NOTFOUND"가 "FOUND"로 매칭되는 버그 (발견/수정, 치명적)
- **증상**: Ubuntu가 없는데도 "[SKIP] Already installed"로 건너뛰고, 존재하지 않는 Ubuntu에 wsl 명령을 실행
- **원인**: `findstr /i "FOUND"`는 부분 문자열 매칭이라 PowerShell이 출력한 `NOTFOUND` 안의 "FOUND"와도 매칭됨
- **수정**: `findstr /i /b /c:"FOUND"` — `/b`로 줄 시작 고정 (NOTFOUND는 N으로 시작하므로 불일치)

#### 5-3. 시뮬레이션으로 검증 완료된 시나리오
| 시나리오 | 결과 |
|----------|------|
| S1 새 PC (WSL 없음) | 레지스트리 2건 → WSL 설치 → 재부팅 안내 종료 ✅ |
| S2 WSL만 있고 Ubuntu 없음 | (수정 후) Ubuntu 설치 경로 진입 ✅ |
| S3 root 계정만 존재 | 계정 생성 안내 → set-default-user → terminate ✅ |
| S4 일반 계정 유지 | 마운트 설정 → 스크립트 복사/실행 → 완료 ✅ |
| S5 비관리자 실행 | STEP 0에서 에러 + exit 1 ✅ |
| 엣지: 빈 사용자명 입력(S3/S4), wsl.conf 기설정, .sh 누락 | 모두 정상 처리 ✅ |

---

### 6단계 - 3_mcp_setup.bat 시뮬레이션 테스트 및 버그 수정 (2026-06-10)

**방법**: 5단계와 동일한 mock 방식 + 추가 격리
- `net`/`taskkill`/`timeout` mock 추가 (실행 중인 Claude Desktop 보호)
- `APPDATA`를 `_test\fake_appdata`로 돌려 실제 Claude 설정 파일 보호
- 실행: `cmd /c "_test\runner_mcp.bat M1 < _test\in_M1.txt"` (M1~M5)

#### 6-1. 파일 전체가 LF 줄 끝 (3-5 재발, 치명적)
- **증상**: 실행 시 줄이 뒤섞여 엉뚱한 토큰('https:' 등)이 명령으로 실행됨
- **원인**: WSL 편집 후 CRLF 재변환 누락 — CR이 0개였음
- **수정**: CRLF 변환

#### 6-2. 비ASCII 문자(한글/이모지/박스문자)로 인한 파싱 깨짐 (3-6 동일, 치명적)
- **증상**: CRLF 수정 후에도 `'═══...' is not recognized` 오류 다수, 종료코드 9009
- **원인**: cmd는 배치 파일을 바이트 오프셋으로 줄 분할 — 멀티바이트 문자가 있으면 `chcp 65001`로도 오프셋이 어긋나 줄 중간부터 재해석함
- **수정**: 1번 파일과 동일하게 UI 텍스트 전체를 영문 ASCII로 재작성, `chcp 65001` 제거

#### 6-3. 생성된 JSON에 `^&^&`가 리터럴로 저장됨 (치명적)
- **증상**: config의 args에 `source ~/.nvm/nvm.sh ^&^& npx ...`가 그대로 들어감 → MCP 서버 기동 시 bash 구문 오류
- **원인**: 큰따옴표 안에서 `^`는 이스케이프가 아니라 일반 문자 (교훈 3과 동일 계열)
- **수정**: 따옴표 안이므로 그냥 `&&`로 작성

#### 6-4. Claude 재시작 AUMID의 `!` 소실
- **증상**: `Start-Process 'shell:AppsFolder\Claude_pzs8sxrjxfjjc!Claude'`가 `...xfjjcClaude`로 전달됨 → 재시작 실패
- **원인**: EnableDelayedExpansion이 `!`를 변수 확장 문법으로 삼켜버림
- **수정**: STEP 5를 `setlocal DisableDelayedExpansion` ~ `endlocal`로 감쌈

#### 6-5. Claude 설치 재확인이 항상 stale errorlevel 사용
- **증상**: 미설치 → 설치 후 Enter를 눌러도 결과가 블록 진입 전 값으로 판정됨
- **원인**: `if "%CLAUDE_INSTALLED%"=="0" ( ... if %errorLevel% ... )` — 블록 전체가 한 번에 파싱되며 `%errorLevel%`이 파싱 시점 값으로 고정됨 (3-8과 동일 계열)
- **수정**: `!errorLevel!`로 교체

#### 6-6. 괄호 블록 안의 `::` 주석이 파싱을 깨뜨림 (신규 발견)
- **증상**: `'(' is not recognized`, "드라이브를 찾을 수 없습니다", 블록이 중간에 닫혀 이후 줄이 무조건 실행됨
- **원인**: `::`는 레이블 문법을 악용한 주석이라 `( ... )` 블록 안에서는 비정상 동작 (원본 STEP 4의 두 분기 모두에 존재했음)
- **수정**: 블록 안 주석은 `rem` 사용 또는 블록 밖으로 이동

#### 6-7. 검증 완료된 시나리오
| 시나리오 | 결과 |
|----------|------|
| M1 비관리자 실행 | 에러 + exit 1 ✅ |
| M2 Claude 있음 + 설정 없음 | 폴더 생성 → 새 config 작성 (JSON 유효, `&&` 정상) ✅ |
| M3 MCP 기설정 + 유지(n) | 현 설정 유지 + exit 0 ✅ |
| M4 preferences 병합 + 재설정(y) | 날짜 백업 생성 → PS 병합 호출 (인자 정상, `!` 보존) ✅ |
| M5a 미설치 + 설치 안 함 | 재확인 실패 → 에러 + exit 1 ✅ |
| M5b 미설치 + 대기 중 설치 | 재확인 성공 → 끝까지 완료 ✅ |
| 실제 PowerShell JSON 병합 (mock 미사용) | preferences 보존 + mcpServers 추가 확인 ✅ |

---

### 7단계 - 2_ubuntu_setup.sh 시뮬레이션 테스트 및 버그 수정 (2026-06-10)

**방법**: bash 스크립트라 WSL에서 직접 실행. 격리 장치:
- **가짜 HOME** (`_test/home_U*`) — `.bashrc`, `.gitconfig`, `~/.ssh` 등 실제 홈 보호
- **통제된 PATH** — mock(`scen_bin_U*`) + 핵심 유틸 화이트리스트(`safe_bin`)만. "미설치" = PATH에 없음
- **설치 상태 변화 시뮬레이션** — mock `apt`/`nvm`/`npm`이 설치 시점에 mock 실행 파일을 생성
- 네트워크 호출(curl/gh login/ssh -T) 전부 mock
- 실행: `bash _test/runner_sh.sh U1 < _test/in_U1.txt` (U1/U2/U2b/U3)

#### 7-1. SSH 키 생성 실패가 성공으로 표시됨 (치명적)
- **증상**: `~/.ssh` 폴더가 없는 새 시스템에서 `ssh-keygen`이 "Saving key failed"로 실패하는데도 "✅ SSH 키 생성 완료" 출력, 공개키 cat도 실패
- **원인**: `mkdir -p ~/.ssh`가 ssh-keygen **뒤**에 있었고, keygen 결과를 확인하지 않음
- **수정**: `mkdir -p ~/.ssh && chmod 700 ~/.ssh`를 keygen 앞으로 이동 + `if ! ssh-keygen...` 실패 분기 추가

#### 7-2. .bashrc에 저장한 토큰을 재실행 시 인식 못 함
- **증상**: 토큰을 저장해도 매 실행마다 "📝 입력 필요"로 다시 요구됨
- **원인**: `source ~/.bashrc`는 Ubuntu 기본 .bashrc 상단의 비대화형 가드(`case $- in *i*)... return`)에 막혀 하단의 토큰 export까지 도달하지 못함
- **수정**: `load_token` 함수 추가 — .bashrc에서 `grep`으로 토큰 줄을 직접 추출해 export. 사전 점검/STEP 9/STEP 12/최종 요약에 적용

#### 7-3. .bashrc 없을 때 grep 에러 노출 (minor)
- **증상**: STEP 3에서 `grep: ~/.bashrc: No such file or directory` 출력
- **수정**: `2>/dev/null` 추가

#### 7-4. 검증 완료된 시나리오
| 시나리오 | 결과 |
|----------|------|
| U1 완전 새 Ubuntu | apt→nvm→node→claude→git 설정→gh 로그인→토큰→MCP→SSH 키 실제 생성(권한 600/700 확인) ✅ |
| U2 전부 설치됨 | 13단계 전부 SKIP ✅ |
| U2b 토큰이 .bashrc에만 | (수정 후) 사전 점검부터 ✅ 인식, 재입력 요구 없음 ✅ |
| U3 첫 질문에서 취소 | "취소했습니다" + exit 0 ✅ |

---

## 주요 CMD 배치 파일 작성 시 주의사항 (이번 작업에서 얻은 교훈)

1. **`for /f` 내부 이중 따옴표 금지** — temp 파일로 우회
2. **`echo` 안에 `>` 사용 금지** — 항상 리다이렉트로 처리됨
3. **`"..."` 안에서도 `>` 는 리다이렉트** — bash 문자열의 `>` 는 CMD 레벨에서 처리
4. **WSL 편집 후 반드시 CRLF 재변환** — `python3 -c "...replace..."`
5. **비대화형 WSL 명령은 OOBE를 우회** — `wsl --list --all` (PowerShell) 으로 설치 확인
6. **bash glob**: `[text]` 는 반드시 따옴표로 감쌀 것
7. **`wsl --manage --set-default-user` 후 반드시 `wsl --terminate`** — 설정 변경이 실제 적용되려면 인스턴스 재시작 필요
8. **`set /p`는 빈 입력이면 errorlevel=1** — 이후 `if %errorLevel%` 검사가 오판할 수 있음. 성공/실패 판정은 `&&` / `||` 사용
9. **`findstr "단어"`는 부분 문자열 매칭** — FOUND가 NOTFOUND와도 매칭됨. `/b /c:"단어"` 등으로 앵커 필요
10. **배치 파일에 비ASCII 문자 금지 (한글/이모지/박스문자)** — `chcp 65001`로도 cmd의 바이트 오프셋 줄 분할이 어긋남. UI 텍스트는 영문 ASCII로
11. **`( ... )` 블록 안에서 `::` 주석 금지** — 블록 파싱이 깨짐. 블록 안에서는 `rem` 사용
12. **delayed expansion 켜진 상태에서 리터럴 `!` 주의** — 문자열 안의 `!`가 소리 없이 사라짐. 해당 구간만 `setlocal DisableDelayedExpansion`
13. **(bash) 스크립트에서 `source ~/.bashrc`로 값 재로드 금지** — 비대화형 가드가 중간에 return함. 필요한 값은 grep으로 직접 추출
14. **(bash) 외부 명령 성공을 가정하고 ✅ 출력 금지** — ssh-keygen 등은 실패할 수 있음. 결과 확인 후 성공/실패 분기
