@echo off
setlocal EnableDelayedExpansion
:: NOTE: This file must stay encoded in CP949 (Korean ANSI), NOT UTF-8 -
:: the Korean text below turns to mojibake on a Korean Windows console otherwise.
:: Do NOT add "chcp" here: chcp breaks "set /p" reads when stdin is redirected
:: (which is how the _test harness feeds answers).

echo.
echo ==========================================
echo   Claude Code Setup - Windows (클로드 코드 설정 - 윈도우)
echo ==========================================
echo.
echo   BEFORE YOU START: (시작하기 전에)
echo   -----------------------------------------
echo   This script must be run together with: (이 스크립트는 아래 파일들과 함께 실행해야 합니다)
echo     - 2_ubuntu_setup.sh
echo     - 3_mcp_setup.bat
echo.
echo   All 3 files must be in the SAME folder. (3개 파일이 모두 같은 폴더에 있어야 합니다)
echo.
echo   Choose any folder for all 3 files. (3개 파일을 넣을 폴더는 아무 곳이나 괜찮습니다)
echo   Example:  C:\claude_setup\  (예시)
echo             C:\tools\claude\
echo             D:\dev\claude_setup\
echo.
echo   Rules for the folder path: (폴더 경로 규칙)
echo     - No spaces        (bad: C:\My Setup\)  (공백 금지)
echo     - No Korean chars  (bad: C:\setup_korean\)  (한글 금지)
echo     - No special characters ( # %% ! etc )  (특수문자 금지)
echo     - Short and simple is best  (짧고 단순할수록 좋습니다)
echo.
echo   How to create the folder: (폴더 만드는 방법)
echo     1. Open File Explorer  (파일 탐색기 열기)
echo     2. Go to C:\ (or any drive)  (C:\ 또는 원하는 드라이브로 이동)
echo     3. Create your folder (e.g. claude_setup)  (폴더 만들기)
echo     4. Copy all 3 files into that folder  (3개 파일을 그 폴더에 복사)
echo     5. Right-click this .bat file  (이 .bat 파일을 마우스 오른쪽 클릭 후)
echo        and select "Run as administrator"  ("관리자 권한으로 실행" 선택)
echo   -----------------------------------------
echo.
set /p READY="  Ready to start? Press Enter to continue... (준비되면 Enter를 누르세요)"
echo.

:: Log file - use script's folder, fallback to C:\
:: NOTE: must use || here. "set /p READY" above leaves errorlevel=1 when the
:: user presses Enter on an empty line, so "if %errorLevel% neq 0" after a
:: successful echo would falsely trigger the C:\ fallback.
set "LOG=%~dp0claude_setup_log.txt"
(echo Claude Code Setup Log > "%LOG%") 2>nul || (
    set "LOG=C:\claude_setup_log.txt"
    echo Claude Code Setup Log > "!LOG!"
)
echo Started: %date% %time% >> "%LOG%"
echo Script location: %~dp0 >> "%LOG%"

echo ==========================================
echo   Log (로그 파일): %LOG%
echo ==========================================
echo.

:: ==========================================
:: STEP 0: Admin Check
:: ==========================================
echo [STEP 0] Checking admin rights... (관리자 권한 확인 중)
echo [STEP 0] Checking admin rights >> "%LOG%"

fltMC >nul 2>&1
if %errorLevel% neq 0 (
    echo [ERROR] Admin rights required! ^(관리자 권한이 필요합니다^)
    echo   Right-click this file and select "Run as administrator" ^(이 파일을 마우스 오른쪽 클릭 후 "관리자 권한으로 실행" 선택^)
    echo [ERROR] Not admin >> "%LOG%"
    pause
    exit /b 1
)
echo [OK] Admin rights confirmed (관리자 권한 확인됨)
echo [OK] Admin rights confirmed >> "%LOG%"
echo.

:: ==========================================
:: STEP 1: Developer Mode
:: ==========================================
echo [STEP 1] Developer Mode... (개발자 모드 설정)
echo [STEP 1] Developer Mode >> "%LOG%"

set "DEV_KEY=HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock"
set "DEV_MODE=0"
for /f "tokens=3" %%a in ('reg query "%DEV_KEY%" /v AllowDevelopmentWithoutDevLicense 2^>nul') do set "DEV_MODE=%%a"

if "!DEV_MODE!"=="0x1" (
    echo [SKIP] Already enabled ^(이미 활성화됨^)
    echo [SKIP] Developer mode already enabled >> "%LOG%"
) else (
    reg add "%DEV_KEY%" /t REG_DWORD /f /v "AllowDevelopmentWithoutDevLicense" /d "1" >nul 2>&1
    echo [OK] Enabled ^(활성화 완료^)
    echo [OK] Developer mode enabled >> "%LOG%"
)
echo.

:: ==========================================
:: STEP 2: App Install Source
:: ==========================================
echo [STEP 2] App install source... (앱 설치 소스 설정)
echo [STEP 2] App install source >> "%LOG%"

set "APP_SRC=0"
for /f "tokens=3" %%a in ('reg query "HKLM\SOFTWARE\Policies\Microsoft\Windows\Appx" /v AllowAllTrustedApps 2^>nul') do set "APP_SRC=%%a"

if "!APP_SRC!"=="0x1" (
    echo [SKIP] Already set ^(이미 설정됨^)
    echo [SKIP] App install source already set >> "%LOG%"
) else (
    reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows\Appx" /t REG_DWORD /f /v "AllowAllTrustedApps" /d "1" >nul 2>&1
    echo [OK] Configured ^(설정 완료^)
    echo [OK] App install source configured >> "%LOG%"
)
echo.

:: ==========================================
:: STEP 3: WSL
:: ==========================================
echo [STEP 3] WSL... (WSL 설치 확인)
echo [STEP 3] WSL >> "%LOG%"

wsl -l -v >nul 2>&1
if %errorLevel% neq 0 (
    echo [INFO] WSL not found. Installing... ^(WSL이 없어 설치를 시작합니다^)
    echo NOTE: Reboot required after install. Run this file again after reboot. ^(설치 후 재부팅 필요. 재부팅 후 이 파일을 다시 실행하세요^)
    set /p CONFIRM="Start WSL install? (WSL 설치를 시작할까요?) (y/N): "
    if /i "!CONFIRM!"=="y" (
        wsl --install
        echo [OK] WSL install started. Reboot your PC then run this file again. ^(WSL 설치 시작됨. PC 재부팅 후 이 파일을 다시 실행하세요^)
        echo [OK] WSL install started >> "%LOG%"
        pause
        exit /b 0
    ) else (
        echo Cancelled. ^(취소됨^)
        pause
        exit /b 0
    )
) else (
    echo [SKIP] Already installed ^(이미 설치됨^)
    echo [SKIP] WSL already installed >> "%LOG%"
)
echo.

:: ==========================================
:: STEP 4: Ubuntu Check
:: ==========================================
echo [STEP 4] Ubuntu... (우분투 설치 확인)
echo [STEP 4] Ubuntu >> "%LOG%"

:: Use a temp file to avoid variable scoping issues with for/if
set "TMPCHECK=%TEMP%\ubuntu_check.txt"
powershell -NoProfile -Command "& { try { $r = (wsl --list --quiet 2>$null) | Out-String; if ($r -match 'ubuntu') { 'FOUND' } else { 'NOTFOUND' } } catch { 'NOTFOUND' } }" > "%TMPCHECK%" 2>nul

set "UBUNTU_FOUND=0"
:: /b anchors the match at line start - plain "FOUND" would also match "NOTFOUND"
findstr /i /b /c:"FOUND" "%TMPCHECK%" >nul 2>&1
if %errorLevel% equ 0 set "UBUNTU_FOUND=1"

:: Double check using --all flag (safe - does NOT run anything inside Ubuntu)
if "!UBUNTU_FOUND!"=="0" (
    powershell -NoProfile -Command "if ((wsl --list --all 2>$null | Out-String) -match 'ubuntu') { exit 0 } else { exit 1 }" >nul 2>&1
    if !errorLevel! equ 0 set "UBUNTU_FOUND=1"
)

del "%TMPCHECK%" >nul 2>&1
echo   Ubuntu found: !UBUNTU_FOUND! >> "%LOG%"
echo   Ubuntu found: !UBUNTU_FOUND!  (우분투 감지 여부: 1=있음, 0=없음)

if "!UBUNTU_FOUND!"=="1" (
    echo [SKIP] Already installed ^(이미 설치됨^)
    echo [SKIP] Ubuntu already installed >> "%LOG%"
    echo.
    goto :STEP5
)

:: Ubuntu not found - install
echo [INFO] Ubuntu not found. Installing... (우분투가 없어 설치를 시작합니다)
echo [INFO] Ubuntu not found >> "%LOG%"
echo.
echo ------------------------------------------
echo   Ubuntu will install and open automatically. (우분투가 자동으로 설치되고 창이 열립니다)
echo   Follow the prompts in the Ubuntu window: (우분투 창의 안내를 따라 진행하세요)
echo.
echo   [Prompt 1]  Enter new UNIX username: (새 사용자 이름 입력)
echo       Type your username, press Enter (사용자 이름 입력 후 Enter)
echo       Lowercase only, no spaces (e.g. icaru)  (소문자만, 공백 금지)
echo.
echo   [Prompt 2]  New password: (새 비밀번호 입력)
echo       Type a password, press Enter (비밀번호 입력 후 Enter)
echo       Input is INVISIBLE - this is normal (입력해도 화면에 표시되지 않는 것이 정상입니다)
echo.
echo   [Prompt 3]  Retype new password: (비밀번호 다시 입력)
echo       Type the same password, press Enter (같은 비밀번호 입력 후 Enter)
echo.
echo   When Ubuntu shows "Installation successful!", (우분투 창에 설치 성공 메시지가 표시되면)
echo   close the Ubuntu window, return here, (우분투 창을 닫고 여기로 돌아와서)
echo   and press any key to continue. (아무 키나 눌러 계속하세요)
echo ------------------------------------------
echo.
pause
wsl --install -d Ubuntu
echo.
echo [INFO] Ubuntu install triggered >> "%LOG%"
echo   If the Ubuntu window did not open, (우분투 창이 열리지 않았다면)
echo   launch it from the Start Menu manually. (시작 메뉴에서 직접 실행하세요)
echo.
pause
exit /b 0

:STEP5
:: ==========================================
:: STEP 5: WSL Account Check & Mount Permissions
:: ==========================================
echo [STEP 5] WSL account check and mount permissions... (WSL 계정 확인 및 마운트 권한 설정)
echo [STEP 5] Start >> "%LOG%"

:: Detect WSL default user via temp file
set "WSL_USER="
set "TMPUSER=%TEMP%\_wsl_user.txt"
wsl -e whoami > "%TMPUSER%" 2>nul
if exist "%TMPUSER%" (
    set /p WSL_USER=<"%TMPUSER%"
    del "%TMPUSER%" >nul 2>&1
)
echo [STEP 5] WSL user=[!WSL_USER!] >> "%LOG%"

if "!WSL_USER!"=="" goto :S5_MOUNT
if "!WSL_USER!"=="root" goto :S5_ROOT

:: --- Normal user ---
echo [INFO] Current WSL default user: !WSL_USER!  (현재 WSL 기본 사용자)
echo [INFO] WSL user: !WSL_USER! >> "%LOG%"
echo.
set /p CHANGE_USER="  Change to a different user? (다른 사용자로 변경할까요?) (y/N): "
if /i "!CHANGE_USER!"=="y" goto :S5_CHANGE
echo [INFO] Keeping current user: !WSL_USER!  (현재 사용자 유지)
echo [INFO] User unchanged >> "%LOG%"
goto :S5_MOUNT

:: --- Root user (OOBE skipped) ---
:S5_ROOT
echo [WARN] Default user is root - Ubuntu setup incomplete (기본 사용자가 root - 우분투 설정 미완료)
echo [WARN] Default user is root >> "%LOG%"
echo.
echo ------------------------------------------
echo   A regular user account is needed. (일반 사용자 계정이 필요합니다)
echo   Running Ubuntu as root is not safe. (root로 우분투를 사용하는 것은 안전하지 않습니다)
echo ------------------------------------------
echo.
set /p NEW_USER="  Username to create (생성할 사용자 이름) (e.g. icaru): "
if "!NEW_USER!"=="" (
    echo [SKIP] No username - continuing as root ^(이름 미입력 - root로 계속 진행^)
    echo [SKIP] Root user kept >> "%LOG%"
    goto :S5_MOUNT
)
goto :S5_OPEN_UBUNTU

:: --- Change existing user ---
:S5_CHANGE
set /p NEW_USER="  New username (새 사용자 이름 - 소문자, 공백 금지) (lowercase, no spaces): "
if "!NEW_USER!"=="" (
    echo [SKIP] No username - keeping current user ^(이름 미입력 - 현재 사용자 유지^)
    echo [SKIP] No new username >> "%LOG%"
    goto :S5_MOUNT
)

:: --- Open Ubuntu and guide user creation ---
:S5_OPEN_UBUNTU
echo.
echo ------------------------------------------
echo   Ubuntu will open now. (이제 우분투 창이 열립니다)
echo   Run the right commands for your case: (상황에 맞는 명령어를 실행하세요)
echo.
echo   [ If "!NEW_USER!" is a NEW account ]  (새로 만드는 계정인 경우)
echo     sudo adduser !NEW_USER!
echo.
echo   [ If "!NEW_USER!" already EXISTS ]  (이미 있는 계정인 경우)
echo     sudo passwd !NEW_USER!
echo.
echo   [ Always run this regardless ]  (어떤 경우든 항상 실행)
echo     sudo usermod -aG sudo !NEW_USER!
echo.
echo   When done, CLOSE the Ubuntu window. (완료 후 우분투 창을 닫으세요)
echo ------------------------------------------
echo.
pause
start wsl -d Ubuntu
echo.
echo   Press any key after closing Ubuntu... (우분투를 닫은 후 아무 키나 누르세요)
pause
echo.
echo [INFO] Setting default user: !NEW_USER! >> "%LOG%"
wsl --manage Ubuntu --set-default-user "!NEW_USER!" >nul 2>&1
if !errorLevel! neq 0 ubuntu config --default-user "!NEW_USER!" >nul 2>&1
if !errorLevel! equ 0 (
    echo [OK] Default user set to: !NEW_USER!  ^(기본 사용자 설정 완료^)
    echo [OK] Default user set >> "%LOG%"
) else (
    echo [WARN] Could not set default user automatically. ^(기본 사용자 자동 설정 실패^)
    echo   Run this manually in PowerShell: ^(PowerShell에서 아래 명령을 직접 실행하세요^)
    echo   ubuntu config --default-user !NEW_USER!
    echo [WARN] Failed to set default user >> "%LOG%"
)

:: Restart WSL so the new default user takes effect for subsequent wsl -e calls.
:: Without this, the old session is still active and wsl -e still runs as the old user.
wsl --terminate Ubuntu >nul 2>&1
echo [INFO] WSL restarted to apply user change >> "%LOG%"

:: --- Mount permissions ---
:S5_MOUNT
echo.
echo [STEP 5] Mount check >> "%LOG%"
wsl -e bash -c "grep -q metadata /etc/wsl.conf" >nul 2>&1
if %errorLevel% equ 0 (
    echo [SKIP] Mount already configured ^(마운트 이미 설정됨^)
    echo [SKIP] WSL mount already configured >> "%LOG%"
) else (
    echo   Note: Enter your Ubuntu password if prompted. ^(비밀번호를 물으면 우분투 비밀번호를 입력하세요^)
    wsl -e bash -c "echo '[automount]' | sudo tee -a /etc/wsl.conf && echo 'options = metadata,umask=22,fmask=11' | sudo tee -a /etc/wsl.conf"
    echo [OK] Mount permissions configured ^(마운트 권한 설정 완료^)
    echo [OK] WSL mount configured >> "%LOG%"
)
echo.

:: ==========================================
:: STEP 6: Copy .sh to WSL
:: ==========================================
echo [STEP 6] Preparing Ubuntu script... (우분투 스크립트 준비 중)
echo [STEP 6] Preparing Ubuntu script >> "%LOG%"

set "SH_FILE=%~dp02_ubuntu_setup.sh"

if not exist "!SH_FILE!" (
    echo [ERROR] 2_ubuntu_setup.sh not found! ^(2_ubuntu_setup.sh 파일을 찾을 수 없습니다^)
    echo   Folder: %~dp0  ^(현재 폴더^)
    echo   Put all 3 files in the same folder. ^(3개 파일을 같은 폴더에 넣으세요^)
    echo [ERROR] sh file not found >> "%LOG%"
    pause
    exit /b 1
)

echo   Source: !SH_FILE! >> "%LOG%"

:: Convert Windows path to WSL path via PowerShell
for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "& { $f = '%SH_FILE:\=/%'; $d = $f.Substring(0,1).ToLower(); '/mnt/' + $d + $f.Substring(2) }"`) do set "WSL_PATH=%%i"

echo   WSL path: !WSL_PATH!  (WSL 경로)
echo   WSL path: !WSL_PATH! >> "%LOG%"

wsl -e bash -c "cp '!WSL_PATH!' ~/2_ubuntu_setup.sh && chmod +x ~/2_ubuntu_setup.sh"
if %errorLevel% neq 0 (
    echo.
    echo [ERROR] Failed to copy script to WSL! ^(WSL로 스크립트 복사 실패^)
    echo   Current folder: %~dp0  ^(현재 폴더^)
    echo.
    echo   SOLUTION: Move all 3 files to a simple ASCII path. ^(해결법: 3개 파일을 단순한 영문 경로로 옮기세요^)
    echo   Example: C:\claude_setup\  ^(예시^)
    echo   Rules: no spaces, no Korean, no special characters. ^(규칙: 공백, 한글, 특수문자 금지^)
    echo   Then run this file again. ^(그 후 이 파일을 다시 실행하세요^)
    echo [ERROR] Copy to WSL failed >> "%LOG%"
    pause
    exit /b 1
)
echo [OK] Script ready (스크립트 준비 완료)
echo [OK] Script ready >> "%LOG%"
echo.

:: ==========================================
:: STEP 7: Run Ubuntu Script
:: ==========================================
echo ------------------------------------------
echo   Starting Ubuntu setup... (우분투 설정을 시작합니다)
echo   Will pause when input is needed. (입력이 필요하면 잠시 멈춥니다)
echo ------------------------------------------
echo.
echo Press any key to continue into Ubuntu... (아무 키나 누르면 우분투 설정으로 진행합니다)
pause > nul

echo [STEP 7] Running Ubuntu script >> "%LOG%"
wsl -e bash ~/2_ubuntu_setup.sh

echo.
echo [OK] Ubuntu script complete (우분투 스크립트 완료)
echo [OK] Ubuntu script complete >> "%LOG%"
echo.

:: ==========================================
:: STEP 8: Claude Desktop
:: ==========================================
echo [STEP 8] Checking Claude Desktop... (클로드 데스크톱 확인 중)
echo [STEP 8] Claude Desktop >> "%LOG%"

powershell -NoProfile -Command "Get-AppxPackage -Name '*Claude*' -ErrorAction SilentlyContinue" 2>nul | findstr /i "claude" >nul 2>&1
if %errorLevel% equ 0 (
    echo [SKIP] Already installed ^(이미 설치됨^)
    echo [SKIP] Claude Desktop already installed >> "%LOG%"
) else (
    echo.
    echo ------------------------------------------
    echo   Claude Desktop install required ^(클로드 데스크톱 설치 필요^)
    echo ------------------------------------------
    echo   1. Browser opens now ^(브라우저가 곧 열립니다^)
    echo   2. Click "Download for Windows" ^("Download for Windows" 클릭^)
    echo   3. Right-click Claude Setup.exe ^(Claude Setup.exe 마우스 오른쪽 클릭^)
    echo      - Run as administrator ^(관리자 권한으로 실행^)
    echo   4. Press Enter here when done ^(설치 완료 후 여기서 Enter^)
    echo ------------------------------------------
    echo.
    start https://claude.ai/download
    set /p WAIT="  Press Enter after install (설치 후 Enter): "
    echo [OK] Claude Desktop step done >> "%LOG%"
)
echo.

:: ==========================================
:: Done
:: ==========================================
echo Finished: %date% %time% >> "%LOG%"
echo.
echo ==========================================
echo   All steps complete! (모든 단계 완료)
echo ==========================================
echo   Next: Run 3_mcp_setup.bat as admin (다음: 3_mcp_setup.bat을 관리자 권한으로 실행하세요)
echo   Log : %LOG%  (로그 파일)
echo ==========================================
echo.
pause
