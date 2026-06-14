@echo off
chcp 65001 >nul
title Claude Code Setup - Sandbox Simulation

echo.
echo  +----------------------------------------------------------+
echo  ^|  Claude Code Setup - Sandbox / Simulation Mode           ^|
echo  +----------------------------------------------------------+
echo.
powershell -NoProfile -Command "Write-Host '  [샌드박스 시뮬레이션 모드]  변경 없이 미리 확인' -ForegroundColor Cyan"
powershell -NoProfile -Command "Write-Host '  현재 시스템 상태를 분석하고 수행될 작업을 보여줍니다.' -ForegroundColor White"
powershell -NoProfile -Command "Write-Host '  아무것도 설치되거나 변경되지 않습니다.' -ForegroundColor White"
powershell -NoProfile -Command "Write-Host ''"
powershell -NoProfile -Command "Write-Host '  실제 설치는 setup.bat 을 실행하세요.' -ForegroundColor DarkGray"
echo.

REM -- Ensure install.ps1 has UTF-8 BOM (required for Korean text in PowerShell 5)
powershell -NoProfile -Command "$f='%~dp0install.ps1'; $b=[IO.File]::ReadAllBytes($f); if($b[0] -ne 239){$c=[IO.File]::ReadAllText($f,[Text.Encoding]::UTF8); [IO.File]::WriteAllText($f,$c,[Text.UTF8Encoding]::new($true)); Write-Host '  [BOM fix applied]' -ForegroundColor DarkGray}"

echo  Press any key to start...
pause >nul
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -DryRun

echo.
powershell -NoProfile -Command "Write-Host '  시뮬레이션 완료. 실제 설치: setup.bat 실행' -ForegroundColor Green"
echo  Simulation complete. Run setup.bat for actual install.
echo.
pause
