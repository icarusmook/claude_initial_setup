@echo off
powershell -NoProfile -ExecutionPolicy Bypass "$lines=(gc '%~f0');$s=$lines.IndexOf('##PS##')+1;$e=$lines.IndexOf('##END##')-1;iex ($lines[$s..$e]-join[char]10)"
exit /b
##PS##
Write-Host "Claude Code 탭 제목 자동설정 - 설치 스크립트" -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan

$binDir    = "$env:USERPROFILE\bin"
$claudeDir = "$env:USERPROFILE\.claude"

# [1] bin 디렉토리 생성
if (-not (Test-Path $binDir)) {
    New-Item -ItemType Directory -Path $binDir | Out-Null
    Write-Host "[1/5] $binDir 생성" -ForegroundColor Green
} else {
    Write-Host "[1/5] $binDir 이미 존재" -ForegroundColor Cyan
}

# [2] claude.exe 탐색
$claudeExe = $null
foreach ($c in @(
    "$env:APPDATA\npm\node_modules\@anthropic-ai\claude-code\bin\claude.exe",
    "$env:LOCALAPPDATA\npm\node_modules\@anthropic-ai\claude-code\bin\claude.exe"
)) { if (Test-Path $c) { $claudeExe = $c; break } }

if (-not $claudeExe) {
    try {
        $w = & where.exe claude.exe 2>$null
        if ($w) { $claudeExe = ($w | Select-Object -First 1) }
    } catch {}
}
if (-not $claudeExe) {
    Write-Host "[ERROR] claude.exe를 찾을 수 없습니다." -ForegroundColor Red
    Write-Host "        npm install -g @anthropic-ai/claude-code 후 재실행하세요." -ForegroundColor Yellow
    Read-Host "Enter 키를 누르면 종료합니다"
    exit 1
}
Write-Host "[2/5] claude.exe: $claudeExe" -ForegroundColor Green

# [3] 스크립트 파일 4개 생성
## claude.bat (경로는 현재 머신 기준으로 확정 기입)
$claudeBat = @"
@echo off
set CLAUDE_SESSION_ID=%RANDOM%%RANDOM%
title Claude Code - %CD%
start "" /b powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$binDir\claude-title-watcher.ps1" -SessionId "%CLAUDE_SESSION_ID%"
"$claudeExe" %*
echo.>"$env:USERPROFILE\.claude-title-stop-%CLAUDE_SESSION_ID%"
"@
[System.IO.File]::WriteAllText("$binDir\claude.bat", $claudeBat, [System.Text.Encoding]::ASCII)

## claude-title-watcher.ps1 (실행 시점에 USERPROFILE 참조)
$watcher = @'
param([string]$SessionId = "0")
$h        = $env:USERPROFILE
$reqFile  = "$h\.claude-title-req-$SessionId"
$stopFile = "$h\.claude-title-stop-$SessionId"
$logFile  = "$h\.claude-title-watcher.log"
$maxWidth = 40

"[$(Get-Date -Format 'HH:mm:ss')] Watcher started (PID: $PID, Session: $SessionId)" | Out-File $logFile -Append -Encoding utf8

$currentTitle = ""
$scrollPos    = 0
$needsScroll  = $false
$scrollPadded = ""

while ($true) {
    if (Test-Path $stopFile) {
        "[$(Get-Date -Format 'HH:mm:ss')] Stop file found, exiting." | Out-File $logFile -Append -Encoding utf8
        Remove-Item $stopFile -Force -ErrorAction SilentlyContinue
        break
    }
    if (Test-Path $reqFile) {
        try {
            $newTitle = (Get-Content $reqFile -Raw -ErrorAction Stop).Trim()
            Remove-Item $reqFile -Force -ErrorAction SilentlyContinue
            "[$(Get-Date -Format 'HH:mm:ss')] Found req: '$newTitle'" | Out-File $logFile -Append -Encoding utf8
            $currentTitle = $newTitle
            $scrollPos    = 0
            $needsScroll  = $currentTitle.Length -gt $maxWidth
            if ($needsScroll) { $scrollPadded = $currentTitle + "   " }
        } catch {
            "[$(Get-Date -Format 'HH:mm:ss')] Error: $_" | Out-File $logFile -Append -Encoding utf8
        }
    }
    if ($currentTitle) {
        if (-not $needsScroll) {
            [Console]::Title = $currentTitle
            Start-Sleep -Milliseconds 500
        } else {
            $len     = $scrollPadded.Length
            $end     = $scrollPos + $maxWidth
            $display = if ($end -le $len) {
                $scrollPadded.Substring($scrollPos, $maxWidth)
            } else {
                $scrollPadded.Substring($scrollPos) + $scrollPadded.Substring(0, $end - $len)
            }
            [Console]::Title = $display
            $scrollPos = ($scrollPos + 1) % $len
            Start-Sleep -Milliseconds 300
        }
    } else {
        Start-Sleep -Milliseconds 500
    }
}
'@
$watcher | Set-Content "$binDir\claude-title-watcher.ps1" -Encoding utf8

## set-claude-title.ps1 / set-claude-title-immediate.ps1
$titleScript = @'
$sessionId = if ($env:CLAUDE_SESSION_ID) { $env:CLAUDE_SESSION_ID } else { "0" }
"Claude Code - $($PWD.Path)" | Out-File "$env:USERPROFILE\.claude-title-req-$sessionId" -Encoding utf8 -NoNewline
'@
$titleScript | Set-Content "$binDir\set-claude-title.ps1"           -Encoding utf8
$titleScript | Set-Content "$binDir\set-claude-title-immediate.ps1" -Encoding utf8

Write-Host "[3/5] 스크립트 4개 생성 완료" -ForegroundColor Green

# [4] ~/.claude/settings.json — hooks 추가 (기존 설정 보존)
if (-not (Test-Path $claudeDir)) { New-Item -ItemType Directory -Path $claudeDir | Out-Null }
$settingsPath = "$claudeDir\settings.json"

$hookStart = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$binDir\set-claude-title.ps1`""
$hookStop  = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$binDir\set-claude-title-immediate.ps1`""

$newHooks = [PSCustomObject]@{
    SessionStart = @([PSCustomObject]@{ hooks = @([PSCustomObject]@{ type = "command"; command = $hookStart }) })
    Stop         = @([PSCustomObject]@{ hooks = @([PSCustomObject]@{ type = "command"; command = $hookStop  }) })
}

if (Test-Path $settingsPath) {
    $s = Get-Content $settingsPath -Raw | ConvertFrom-Json
    $s | Add-Member -Force -NotePropertyName "hooks" -NotePropertyValue $newHooks
} else {
    $s = [PSCustomObject]@{ hooks = $newHooks }
}
$s | ConvertTo-Json -Depth 10 | Set-Content $settingsPath -Encoding utf8
Write-Host "[4/5] ~/.claude/settings.json 업데이트 완료" -ForegroundColor Green

# [5] Windows Terminal — suppressApplicationTitle 제거
$wtCandidates = @(
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
    "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
)
$wtFound = $false
foreach ($wt in $wtCandidates) {
    if (Test-Path $wt) {
        $wtFound = $true
        $raw = Get-Content $wt -Raw
        if ($raw -match '"suppressApplicationTitle"\s*:\s*true') {
            $raw = $raw -replace ',?\s*"suppressApplicationTitle"\s*:\s*true', ''
            Set-Content $wt $raw -Encoding utf8
            Write-Host "[5/5] suppressApplicationTitle 제거 완료" -ForegroundColor Green
        } else {
            Write-Host "[5/5] suppressApplicationTitle 없음 (이미 정상)" -ForegroundColor Cyan
        }
    }
}
if (-not $wtFound) {
    Write-Host "[5/5][WARN] Windows Terminal settings.json 없음 — 수동 확인 필요" -ForegroundColor Yellow
}

# PATH 체크 및 자동 추가
$userPath = [System.Environment]::GetEnvironmentVariable("PATH", "User")
if ($userPath -notlike "*$binDir*") {
    Write-Host ""
    Write-Host "[WARN] $binDir 가 PATH에 없습니다." -ForegroundColor Yellow
    $add = Read-Host "PATH에 자동 추가할까요? (y/n)"
    if ($add -eq 'y') {
        [System.Environment]::SetEnvironmentVariable("PATH", "$userPath;$binDir", "User")
        Write-Host "       PATH에 추가됨 (새 터미널에서 적용)" -ForegroundColor Green
    }
} else {
    Write-Host "[OK] $binDir 이미 PATH에 포함됨" -ForegroundColor Cyan
}

Write-Host ""
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host " 설치 완료! Claude Code를 재시작하면 적용됩니다." -ForegroundColor Green
Write-Host "===============================================" -ForegroundColor Cyan
##END##
