@echo off
setlocal EnableDelayedExpansion
:: NOTE: This file must stay encoded in CP949 (Korean ANSI), NOT UTF-8 -
:: the Korean text below turns to mojibake on a Korean Windows console otherwise.
:: Do NOT add "chcp" here: chcp breaks "set /p" reads when stdin is redirected
:: (which is how the _test harness feeds answers).

echo.
echo ==========================================
echo   MCP Filesystem Auto Setup (MCP 파일시스템 자동 설정)
echo ==========================================
echo.

:: ----------------------------------------
:: Admin Check
:: ----------------------------------------
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [ERROR] Admin rights required! ^(관리자 권한이 필요합니다^)
    echo   Right-click this file and select "Run as administrator" ^(이 파일을 마우스 오른쪽 클릭 후 "관리자 권한으로 실행" 선택^)
    pause
    exit /b 1
)
echo [OK] Admin rights confirmed (관리자 권한 확인됨)
echo.

:: ----------------------------------------
:: Pre-check
:: ----------------------------------------
echo [CHECK] Checking current state... (현재 상태 확인 중)
echo ------------------------------------------

:: Claude Desktop installed?
set "CLAUDE_INSTALLED=0"
powershell -Command "Get-AppxPackage -Name '*Claude*'" 2>nul | findstr "Claude" > nul 2>&1
if %errorLevel% equ 0 set "CLAUDE_INSTALLED=1"

:: Config folder / file
set "CLAUDE_DIR=%APPDATA%\Claude"
set "CONFIG_FILE=%CLAUDE_DIR%\claude_desktop_config.json"
set "CONFIG_EXISTS=0"
if exist "%CONFIG_FILE%" set "CONFIG_EXISTS=1"

:: MCP already configured?
set "MCP_CONFIGURED=0"
if "%CONFIG_EXISTS%"=="1" (
    findstr /c:"mcpServers" "%CONFIG_FILE%" > nul 2>&1
    if !errorLevel! equ 0 set "MCP_CONFIGURED=1"
)

:: Show results
if "%CLAUDE_INSTALLED%"=="1" (
    echo [O] Claude Desktop installed ^(클로드 데스크톱 설치됨^)
) else (
    echo [X] Claude Desktop NOT installed ^(클로드 데스크톱 미설치^)
)

if "%CONFIG_EXISTS%"=="1" (
    echo [O] Config file exists ^(설정 파일 있음^)
) else (
    echo [X] Config file not found ^(설정 파일 없음^)
)

if "%MCP_CONFIGURED%"=="1" (
    echo [O] MCP already configured ^(MCP 이미 설정됨^)
) else (
    echo [X] MCP not configured ^(MCP 미설정^)
)
echo.

:: MCP already configured - ask to reconfigure
if "%MCP_CONFIGURED%"=="1" (
    echo [INFO] MCP is already configured. ^(MCP가 이미 설정되어 있습니다^)
    echo.
    set /p RECONFIG="  Reconfigure? (다시 설정할까요?) (y/N): "
    if /i "!RECONFIG!" neq "y" (
        echo.
        echo   Keeping current settings. ^(기존 설정을 유지합니다^)
        echo   Check Claude Desktop: Settings - Developer tab, ^(클로드 데스크톱에서 설정 - 개발자 탭을 열어^)
        echo   make sure "filesystem" shows "running". ^("filesystem"이 "running"으로 표시되는지 확인하세요^)
        echo.
        pause
        exit /b 0
    )
)

:: Claude Desktop not installed
if "%CLAUDE_INSTALLED%"=="0" (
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

    rem Re-check. NOTE: must use !errorLevel! - %errorLevel% would expand
    rem when this whole block is parsed, before the install happened.
    rem Also NOTE: never use :: comments inside ( ) blocks - they break parsing.
    powershell -Command "Get-AppxPackage -Name '*Claude*'" 2>nul | findstr "Claude" > nul 2>&1
    if !errorLevel! neq 0 (
        echo [ERROR] Claude Desktop install not detected. ^(클로드 데스크톱 설치가 감지되지 않았습니다^)
        echo   Run this file again after installing. ^(설치 후 이 파일을 다시 실행하세요^)
        pause
        exit /b 1
    )
    echo [OK] Claude Desktop install confirmed ^(클로드 데스크톱 설치 확인됨^)
    echo.
)

:: ----------------------------------------
:: STEP 1: Config folder
:: ----------------------------------------
echo [STEP 1] Checking Claude config folder... (클로드 설정 폴더 확인 중)

if not exist "%CLAUDE_DIR%" (
    mkdir "%CLAUDE_DIR%"
    echo [OK] Config folder created ^(설정 폴더 생성됨^)
) else (
    echo [SKIP] Config folder already exists ^(설정 폴더가 이미 있음^)
)
echo.

:: ----------------------------------------
:: STEP 2: Backup existing config
:: ----------------------------------------
echo [STEP 2] Backing up existing config... (기존 설정 백업 중)

if exist "%CONFIG_FILE%" (
    set "BACKUP_FILE=%CLAUDE_DIR%\claude_desktop_config_backup_%date:~0,4%%date:~5,2%%date:~8,2%.json"
    copy "%CONFIG_FILE%" "!BACKUP_FILE!" > nul
    echo [OK] Backup done ^(백업 완료^): !BACKUP_FILE!
) else (
    echo [SKIP] No existing file - creating new one ^(기존 파일 없음 - 새로 생성^)
)
echo.

:: ----------------------------------------
:: STEP 3: Check existing preferences
:: ----------------------------------------
echo [STEP 3] Checking existing config content... (기존 설정 내용 확인 중)

set "HAS_PREFERENCES=0"
if "%CONFIG_EXISTS%"=="1" (
    findstr /c:"preferences" "%CONFIG_FILE%" > nul 2>&1
    if !errorLevel! equ 0 (
        set "HAS_PREFERENCES=1"
        echo [INFO] Existing preferences found - will keep them ^(기존 환경설정 발견 - 유지합니다^)
    ) else (
        echo [OK] No existing content - creating new ^(기존 내용 없음 - 새로 생성^)
    )
) else (
    echo [OK] No file - creating new ^(파일 없음 - 새로 생성^)
)
echo.

:: ----------------------------------------
:: STEP 4: Create/merge MCP config
:: ----------------------------------------
echo [STEP 4] Writing MCP config file... (MCP 설정 파일 작성 중)

:: Branch 1 merges MCP into existing JSON via PowerShell (keeps preferences).
:: Branch 2 writes a fresh config. && must NOT be escaped as ^&^& inside the
:: double quotes - cmd treats ^ and & literally there, so ^&^& would end up
:: in the JSON and break the bash command at MCP server startup.
if "%HAS_PREFERENCES%"=="1" (
    powershell -Command ^
        "$config = Get-Content '%CONFIG_FILE%' -Raw | ConvertFrom-Json; " ^
        "$mcp = @{ command = 'wsl.exe'; args = @('--exec', 'bash', '-lc', 'source ~/.nvm/nvm.sh && npx -y @modelcontextprotocol/server-filesystem ~/AI/projects') }; " ^
        "$config | Add-Member -NotePropertyName 'mcpServers' -NotePropertyValue @{ filesystem = $mcp } -Force; " ^
        "$config | ConvertTo-Json -Depth 10 | Set-Content '%CONFIG_FILE%'"
    echo [OK] MCP added, existing preferences kept ^(MCP 추가됨, 기존 환경설정 유지^)
) else (
    (
    echo {
    echo   "mcpServers": {
    echo     "filesystem": {
    echo       "command": "wsl.exe",
    echo       "args": [
    echo         "--exec", "bash", "-lc",
    echo         "source ~/.nvm/nvm.sh && npx -y @modelcontextprotocol/server-filesystem ~/AI/projects"
    echo       ]
    echo     }
    echo   }
    echo }
    ) > "%CONFIG_FILE%"
    echo [OK] MCP config file created ^(MCP 설정 파일 생성됨^)
)
echo   File: %CONFIG_FILE%  (설정 파일 위치)
echo.

:: ----------------------------------------
:: STEP 5: Restart Claude Desktop
:: ----------------------------------------
echo [STEP 5] Restarting Claude Desktop... (클로드 데스크톱 재시작 중)

taskkill /f /im "Claude.exe" > nul 2>&1
timeout /t 2 > nul

:: NOTE: delayed expansion must be OFF here - the AppsFolder ID contains
:: "!" which EnableDelayedExpansion would silently strip.
setlocal DisableDelayedExpansion
powershell -Command "Start-Process 'shell:AppsFolder\Claude_pzs8sxrjxfjjc!Claude'" > nul 2>&1
endlocal
timeout /t 3 > nul

echo [OK] Claude Desktop restarted (클로드 데스크톱 재시작됨)
echo.

:: ----------------------------------------
:: Done
:: ----------------------------------------
echo ==========================================
echo   MCP setup complete! (MCP 설정 완료)
echo ==========================================
echo.
echo   How to verify: (확인 방법)
echo     Claude Desktop - Settings - Developer (클로드 데스크톱 - 설정 - 개발자 탭)
echo     "filesystem" should show "running" ("filesystem"이 "running"으로 표시되어야 함)
echo.
echo   Quick test - type this in Claude Desktop: (간단 테스트 - 클로드 데스크톱에 아래처럼 입력해 보세요)
echo     "List the contents of ~/AI/projects"
echo.
echo ==========================================
echo.
pause
