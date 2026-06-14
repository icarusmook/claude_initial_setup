@echo off
:: Scenario runner for 3_mcp_setup.bat
:: - mocks net/taskkill/timeout/powershell via PATH
:: - redirects APPDATA to a fake folder so the real Claude config is never touched
set "TESTDIR=%~dp0"
set "PATH=%TESTDIR%mocks;%PATH%"
set "MOCK_CALLS=%TESTDIR%calls_%1.log"
set "MOCK_STATE=%TESTDIR%state_%1.tmp"
set "APPDATA=%TESTDIR%fake_appdata"
set "MOCK_ADMIN_FAIL=0"
set "MOCK_CLAUDE=1"
set "MOCK_CLAUDE_AFTER=0"
if exist "%MOCK_STATE%" del "%MOCK_STATE%"
echo === scenario %1 === > "%MOCK_CALLS%"

if /i "%1"=="M1" (
    rem Not run as administrator
    set "MOCK_ADMIN_FAIL=1"
)
if /i "%1"=="M2" (
    rem Claude installed, no config file yet (fresh)
    set "MOCK_CLAUDE=1"
)
if /i "%1"=="M3" (
    rem Config with mcpServers already present, user answers N
    set "MOCK_CLAUDE=1"
)
if /i "%1"=="M4" (
    rem Config with mcpServers + preferences, user answers y (reconfigure)
    set "MOCK_CLAUDE=1"
)
if /i "%1"=="M5" (
    rem Claude not installed; MOCK_CLAUDE_AFTER simulates install during wait
    set "MOCK_CLAUDE=0"
    set "MOCK_CLAUDE_AFTER=%2"
)

call "%TESTDIR%sandbox\3_mcp_setup.bat"
echo.
echo RUNNER_EXITCODE=%errorLevel%
