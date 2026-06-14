@echo off
:: Scenario runner - prepends mock dir to PATH and launches the setup bat
set "TESTDIR=%~dp0"
set "PATH=%TESTDIR%mocks;%PATH%"
set "MOCK_CALLS=%TESTDIR%calls_%1.log"
set "MOCK_SHPATH=/mnt/d/AI/__claude_initial_setup/_test/sandbox/2_ubuntu_setup.sh"
set "MOCK_ADMIN_FAIL=0"
echo === scenario %1 === > "%MOCK_CALLS%"

if /i "%1"=="S1" (
    rem Fresh PC: WSL not installed
    set "MOCK_WSL_OK=1"
    set "MOCK_UBUNTU=NOTFOUND"
    set "MOCK_WSLUSER="
    set "MOCK_WSLCONF=1"
    set "MOCK_CLAUDE=0"
)
if /i "%1"=="S2" (
    rem WSL installed, Ubuntu missing
    set "MOCK_WSL_OK=0"
    set "MOCK_UBUNTU=NOTFOUND"
    set "MOCK_WSLUSER="
    set "MOCK_WSLCONF=1"
    set "MOCK_CLAUDE=1"
)
if /i "%1"=="S3" (
    rem Ubuntu installed but OOBE skipped: default user is root
    set "MOCK_WSL_OK=0"
    set "MOCK_UBUNTU=FOUND"
    set "MOCK_WSLUSER=root"
    set "MOCK_WSLCONF=1"
    set "MOCK_CLAUDE=1"
)
if /i "%1"=="S4" (
    rem Ubuntu ready with normal user, wsl.conf not yet configured
    set "MOCK_WSL_OK=0"
    set "MOCK_UBUNTU=FOUND"
    set "MOCK_WSLUSER=icaru"
    set "MOCK_WSLCONF=1"
    set "MOCK_CLAUDE=1"
)
if /i "%1"=="S6" (
    rem Ubuntu ready, wsl.conf already configured
    set "MOCK_WSL_OK=0"
    set "MOCK_UBUNTU=FOUND"
    set "MOCK_WSLUSER=icaru"
    set "MOCK_WSLCONF=0"
    set "MOCK_CLAUDE=1"
)
if /i "%1"=="S5" (
    rem Not run as administrator
    set "MOCK_WSL_OK=0"
    set "MOCK_UBUNTU=FOUND"
    set "MOCK_WSLUSER=icaru"
    set "MOCK_WSLCONF=0"
    set "MOCK_CLAUDE=1"
    set "MOCK_ADMIN_FAIL=1"
)

call "%TESTDIR%sandbox\1_windows_setup.bat"
echo.
echo RUNNER_EXITCODE=%errorLevel%
