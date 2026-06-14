@echo off
chcp 65001 >nul
title Claude Code Windows Native Setup v1.0

echo.
echo  +----------------------------------------------------------+
echo  ^|  Claude Code Windows Native Setup v1.0                   ^|
echo  ^|  Supports: Clean Install / WSL Migration / Resume        ^|
echo  +----------------------------------------------------------+
echo.
powershell -NoProfile -Command "Write-Host '  Claude Code Windows Native 통합 설치 관리자  v1.0' -ForegroundColor Cyan"
powershell -NoProfile -Command "Write-Host '  Clean Install / WSL Migration 자동 감지' -ForegroundColor DarkGray"
echo.

REM -- Check for admin privileges and auto-elevate if needed
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -NoProfile -Command "Write-Host '  관리자 권한이 필요합니다. UAC 창에서 [예]를 클릭하세요...' -ForegroundColor Yellow"
    echo  Administrator privileges required. Click [Yes] on UAC prompt...
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

powershell -NoProfile -Command "Write-Host '  [OK] 관리자 권한으로 실행 중' -ForegroundColor Green"
echo.

REM -- Ensure install.ps1 has UTF-8 BOM (required for Korean text in PowerShell 5)
powershell -NoProfile -Command "$f='%~dp0install.ps1'; $b=[IO.File]::ReadAllBytes($f); if($b[0] -ne 239){$c=[IO.File]::ReadAllText($f,[Text.Encoding]::UTF8); [IO.File]::WriteAllText($f,$c,[Text.UTF8Encoding]::new($true)); Write-Host '  [BOM fix applied]' -ForegroundColor DarkGray}"

powershell -NoProfile -Command "Write-Host '  설치를 시작합니다...' -ForegroundColor White"
echo  Starting installer...
echo.

REM -- Run the main PowerShell installer
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1"

echo.
powershell -NoProfile -Command "Write-Host '  설치 완료.' -ForegroundColor Green"
echo  Done. Log: %USERPROFILE%\claude_setup_log.txt
echo.
pause
