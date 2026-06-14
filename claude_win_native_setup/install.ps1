# ============================================================
# Claude Code Windows Native 통합 설치 스크립트 v1.0
# 지원: Clean Install / WSL Migration / 부분 설치 재개
# 작성일: 2026-06-13
# ============================================================

param(
    [switch]$DryRun   # 시뮬레이션 모드: 감지만 하고 실제 변경 없음
)

$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$ScriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
$LogFile    = "$env:USERPROFILE\claude_setup_log.txt"

# ============================================================
# 유틸리티 함수
# ============================================================

function Write-Log { param($msg)
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$ts  $msg" | Add-Content $LogFile -Encoding UTF8 -ErrorAction SilentlyContinue
}

function Write-Banner {
    Write-Host ""
    Write-Host "  ============================================================" -ForegroundColor DarkCyan
    Write-Host "    Claude Code Windows Native 통합 설치 관리자  v1.0" -ForegroundColor Cyan
    if ($DryRun) {
        Write-Host "    ★  샌드박스 시뮬레이션 모드  (읽기 전용, 변경 없음)  ★" -ForegroundColor Magenta
    }
    Write-Host "  ============================================================" -ForegroundColor DarkCyan
    Write-Host ""
}

function Write-Section { param($msg)
    Write-Host ""
    Write-Host "  ── $msg" -ForegroundColor Cyan
    Write-Log "SECTION: $msg"
}

function Write-Step { param($n, $total, $msg)
    Write-Host ""
    Write-Host "  [$n/$total] $msg" -ForegroundColor Yellow
    Write-Log "STEP $n/$total : $msg"
}

function Write-OK   { param($msg) Write-Host "      OK  $msg" -ForegroundColor Green;  Write-Log "  OK  $msg" }
function Write-SKIP { param($msg) Write-Host "      =>  건너뜀: $msg" -ForegroundColor Cyan;   Write-Log "  SKIP $msg" }
function Write-WARN { param($msg) Write-Host "      !   경고: $msg" -ForegroundColor Yellow; Write-Log "  WARN $msg" }
function Write-ERR  { param($msg) Write-Host "      X   오류: $msg" -ForegroundColor Red;   Write-Log "  ERR  $msg" }
function Write-Info { param($msg) Write-Host "          $msg" -ForegroundColor White }
function Write-Plan { param($msg) Write-Host "      [예정] $msg" -ForegroundColor Magenta }

function Show-UserAction {
    param(
        [string]$Title,
        [string]$Desc,
        [string[]]$Steps
    )
    Write-Host ""
    Write-Host "  +-----------------------------------------------+" -ForegroundColor Magenta
    Write-Host "  |  사용자 작업 필요: $Title" -ForegroundColor Magenta
    Write-Host "  +-----------------------------------------------+" -ForegroundColor Magenta
    if ($Desc) { Write-Host "  $Desc" -ForegroundColor White; Write-Host "" }
    if ($Steps.Count -gt 0) {
        $i = 1
        foreach ($s in $Steps) {
            Write-Host "    ${i}. $s" -ForegroundColor White
            $i++
        }
        Write-Host ""
    }
    if (-not $DryRun) {
        Read-Host "  작업 완료 후 Enter 키를 누르세요"
    } else {
        Write-Host "  [시뮬레이션: 사용자 입력 대기 건너뜀]" -ForegroundColor DarkGray
    }
}

function Refresh-Path {
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" +
                [System.Environment]::GetEnvironmentVariable("Path","User")
}

# ============================================================
# 시작
# ============================================================
Write-Banner
if (-not $DryRun) { Write-Log "========== 설치 시작 ==========" }

# ============================================================
# PHASE 0: 환경 감지
# ============================================================
Write-Section "환경 감지 중..."

$s = [ordered]@{
    WslInstalled        = $false
    WslHasClaude        = $false
    NodeInstalled       = $false
    NodeVersion         = ""
    NodeMajor           = 0
    GitInstalled        = $false
    GitVersion          = ""
    GitUserName         = ""
    GitUserEmail        = ""
    ClaudeWinInstalled  = $false
    ClaudeWinVersion    = ""
    SshDir              = "$env:USERPROFILE\.ssh"
    SshPrivateKeys      = @()
    SshGithubConfigured = $false
    ClaudeDesktop       = $false
    McpConfigPath       = "$env:APPDATA\Claude\claude_desktop_config.json"
    McpFilesystem       = $false
    McpGithub           = $false
    GithubToken         = ""
    ProjectDir          = "$env:USERPROFILE\AI\projects"
    Mode                = "clean"
}

# WSL 감지
Write-Host "    WSL..." -ForegroundColor DarkGray -NoNewline
try {
    $wslOut = & wsl --list --verbose 2>&1
    if ($LASTEXITCODE -eq 0 -and ($wslOut | Out-String) -match '\w') {
        $s.WslInstalled = $true
        Write-Host " 설치됨" -ForegroundColor Green
        # WSL에 claude 있는지
        $wslClaude = wsl bash -lc "command -v claude 2>/dev/null" 2>$null
        if ($wslClaude -and $wslClaude.Trim()) {
            $s.WslHasClaude = $true
            Write-WARN "WSL에 Claude Code 발견 → 마이그레이션 모드로 처리합니다"
        }
    } else {
        Write-Host " 없음" -ForegroundColor DarkGray
    }
} catch {
    Write-Host " 없음" -ForegroundColor DarkGray
}

# Node.js 감지
Write-Host "    Node.js..." -ForegroundColor DarkGray -NoNewline
try {
    $nv = node --version 2>$null
    if ($nv -match "v(\d+)") {
        $s.NodeInstalled = $true
        $s.NodeVersion   = $nv.Trim()
        $s.NodeMajor     = [int]$Matches[1]
        Write-Host " $($s.NodeVersion)" -ForegroundColor Green
    } else { Write-Host " 없음" -ForegroundColor DarkGray }
} catch { Write-Host " 없음" -ForegroundColor DarkGray }

# Git 감지
Write-Host "    Git..." -ForegroundColor DarkGray -NoNewline
try {
    $gv = git --version 2>$null
    if ($gv -match "git version") {
        $s.GitInstalled = $true
        $s.GitVersion   = $gv.Trim()
        $s.GitUserName  = (git config --global user.name  2>$null)
        $s.GitUserEmail = (git config --global user.email 2>$null)
        Write-Host " $($s.GitVersion)" -ForegroundColor Green
    } else { Write-Host " 없음" -ForegroundColor DarkGray }
} catch { Write-Host " 없음" -ForegroundColor DarkGray }

# Claude Code (Windows)
Write-Host "    Claude Code (Windows)..." -ForegroundColor DarkGray -NoNewline
try {
    $cv = claude --version 2>$null
    if ($cv) {
        $s.ClaudeWinInstalled = $true
        $s.ClaudeWinVersion   = $cv.Trim()
        Write-Host " $($s.ClaudeWinVersion)" -ForegroundColor Green
    } else { Write-Host " 없음" -ForegroundColor DarkGray }
} catch { Write-Host " 없음" -ForegroundColor DarkGray }

# SSH 키 감지
Write-Host "    SSH 키..." -ForegroundColor DarkGray -NoNewline
if (Test-Path $s.SshDir) {
    $privateKeys = Get-ChildItem $s.SshDir -File -ErrorAction SilentlyContinue | Where-Object {
        $_.Extension -ne ".pub" -and
        $_.Name -notin @("known_hosts","known_hosts.old","config","authorized_keys")
    }
    $s.SshPrivateKeys = @($privateKeys | ForEach-Object { $_.Name })
    if ($s.SshPrivateKeys.Count -gt 0) {
        Write-Host " $($s.SshPrivateKeys -join ', ')" -ForegroundColor Green
    } else {
        Write-Host " 없음" -ForegroundColor DarkGray
    }
    $cfgPath = Join-Path $s.SshDir "config"
    if ((Test-Path $cfgPath) -and (Get-Content $cfgPath -Raw -EA SilentlyContinue) -match "github\.com") {
        $s.SshGithubConfigured = $true
    }
} else {
    Write-Host " 폴더 없음" -ForegroundColor DarkGray
}

# Claude Desktop 감지
Write-Host "    Claude Desktop..." -ForegroundColor DarkGray -NoNewline
$cdApp = Get-AppxPackage -Name "*Claude*" -ErrorAction SilentlyContinue
if ($cdApp) { $s.ClaudeDesktop = $true; Write-Host " 설치됨" -ForegroundColor Green }
else { Write-Host " 없음" -ForegroundColor DarkGray }

# MCP 설정 감지
Write-Host "    MCP 설정..." -ForegroundColor DarkGray -NoNewline
if (Test-Path $s.McpConfigPath) {
    try {
        $mcpJson = Get-Content $s.McpConfigPath -Raw | ConvertFrom-Json
        if ($mcpJson.mcpServers.filesystem) { $s.McpFilesystem = $true }
        if ($mcpJson.mcpServers.github)     { $s.McpGithub     = $true }
        $found = @()
        if ($s.McpFilesystem) { $found += "filesystem" }
        if ($s.McpGithub)     { $found += "github" }
        Write-Host " $($found -join ', ')" -ForegroundColor Green
    } catch { Write-Host " 파싱 오류" -ForegroundColor Yellow }
} else {
    Write-Host " 없음" -ForegroundColor DarkGray
}

# GitHub Token
$ghTok = [System.Environment]::GetEnvironmentVariable("GITHUB_PERSONAL_ACCESS_TOKEN", "User")
if ($ghTok) { $s.GithubToken = $ghTok }

# ============================================================
# PHASE 1: 모드 결정 및 확인
# ============================================================
Write-Section "설치 모드 결정"

if ($s.WslHasClaude -and -not $s.ClaudeWinInstalled) {
    $s.Mode = "migrate"
} elseif ($s.ClaudeWinInstalled) {
    $s.Mode = "resume"
} else {
    $s.Mode = "clean"
}

Write-Host ""
switch ($s.Mode) {
    "clean"   {
        Write-Host "  모드: [클린 설치] 처음부터 새로 설치합니다" -ForegroundColor Green
        Write-Host "        Node.js / Git / Claude Code / SSH / MCP 순서로 진행됩니다" -ForegroundColor DarkGray
    }
    "migrate" {
        Write-Host "  모드: [WSL → Windows 마이그레이션] WSL의 Claude를 제거하고" -ForegroundColor Yellow
        Write-Host "        Windows Native로 재설치합니다 (SSH 키 자동 이관)" -ForegroundColor DarkGray
    }
    "resume"  {
        Write-Host "  모드: [부분 설치 재개] 이미 Claude Code가 설치되어 있습니다" -ForegroundColor Cyan
        Write-Host "        누락된 구성 요소만 추가/검증합니다" -ForegroundColor DarkGray
    }
}

Write-Host ""
if (-not $DryRun) {
    $confirm = Read-Host "  이 모드로 진행하시겠습니까? (Enter = 예, N = 취소)"
    if ($confirm -match "^[Nn]$") { Write-Host "  취소되었습니다." -ForegroundColor Yellow; exit 0 }
} else {
    Write-Host "  [시뮬레이션 모드: 실제 변경 없이 수행 예정 작업을 표시합니다]" -ForegroundColor Magenta
}

# ── 총 스텝 수 계산 ──────────────────────────────────────────
$STEPS = if ($s.Mode -eq "migrate") { 11 } else { 10 }
$step  = 0

# ============================================================
# STEP A: WSL 정리 (마이그레이션 모드 전용)
# ============================================================
if ($s.Mode -eq "migrate") {
    $step++
    Write-Step $step $STEPS "WSL Claude Code 정리 및 SSH 키 이관"

    $cleanupSh = Join-Path $ScriptRoot "wsl_cleanup.sh"
    if (-not (Test-Path $cleanupSh)) {
        Write-ERR "wsl_cleanup.sh 파일이 없습니다."
        Write-Info "이 폴더에 wsl_cleanup.sh 파일이 있어야 합니다."
        Write-Info "setup\01_wsl_cleanup.sh 를 wsl_cleanup.sh 이름으로 이 폴더에 복사하세요."
    } else {
        Write-Info "WSL에서 정리 스크립트를 실행합니다..."
        Write-Info "SSH 키를 Windows로 이관하고 WSL의 Claude Code를 제거합니다."
        Write-Host ""

        # Windows 경로를 WSL 경로로 변환
        $driveLetter = $cleanupSh.Substring(0, 1).ToLower()
        $restPath    = $cleanupSh.Substring(2) -replace '\\', '/'
        $wslPath     = "/mnt/$driveLetter$restPath"

        if ($DryRun) {
            Write-Plan "wsl bash `"$wslPath`""
        } else {
            wsl bash "$wslPath"
            Write-OK "WSL 정리 완료"
        }
    }
}

# ============================================================
# STEP: Node.js
# ============================================================
$step++
Write-Step $step $STEPS "Node.js 설치 확인 (v18 이상 필요)"

if ($s.NodeInstalled -and $s.NodeMajor -ge 18) {
    Write-SKIP "Node.js $($s.NodeVersion) 이미 설치됨"
} else {
    if ($s.NodeInstalled) {
        Write-WARN "Node.js $($s.NodeVersion) 는 v18 미만입니다. LTS로 업그레이드합니다."
    } else {
        Write-Info "Node.js가 없습니다. winget으로 LTS 버전을 설치합니다."
    }

    if ($DryRun) {
        Write-Plan "winget install OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements"
    } else {
        if (Get-Command winget -ErrorAction SilentlyContinue) {
            winget install OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
            Refresh-Path
            $nv2 = node --version 2>$null
            if ($nv2) { Write-OK "Node.js $nv2 설치 완료" }
            else {
                Write-WARN "Node.js 설치 후 PATH 반영이 안 됐습니다."
                Write-Info "이 스크립트가 끝난 후 새 터미널을 열어 'node --version' 을 확인하세요."
            }
        } else {
            Write-ERR "winget이 없어 자동 설치 불가"
            Show-UserAction "Node.js 수동 설치" "Node.js를 수동으로 설치하세요:" @(
                "브라우저에서 https://nodejs.org 접속",
                "LTS 버전 다운로드 및 설치",
                "설치 완료 후 터미널을 닫고 다시 실행"
            )
        }
    }
}

# ============================================================
# STEP: Git
# ============================================================
$step++
Write-Step $step $STEPS "Git 설치 확인"

if ($s.GitInstalled) {
    Write-SKIP "Git 이미 설치됨: $($s.GitVersion)"
} else {
    Write-Info "Git이 없습니다. 설치 중..."
    if ($DryRun) {
        Write-Plan "winget install Git.Git --accept-source-agreements --accept-package-agreements"
    } else {
        $gitOk = $false
        if (Get-Command winget -ErrorAction SilentlyContinue) {
            winget install Git.Git --accept-source-agreements --accept-package-agreements
            $gitOk = $true
        } else {
            Write-Info "winget 없음. GitHub에서 직접 다운로드합니다..."
            try {
                $rel = Invoke-RestMethod "https://api.github.com/repos/git-for-windows/git/releases/latest"
                $ast = $rel.assets | Where-Object { $_.name -match "^Git-[\d.]+-64-bit\.exe$" } | Select-Object -First 1
                $ins = "$env:TEMP\$($ast.name)"
                Write-Info "다운로드 중: $($ast.name)"
                Invoke-WebRequest -Uri $ast.browser_download_url -OutFile $ins -UseBasicParsing
                Start-Process -FilePath $ins -ArgumentList "/VERYSILENT","/NORESTART","/NOCANCEL","/SP-" -Wait
                $gitOk = $true
            } catch {
                Write-ERR "Git 자동 설치 실패: $_"
                Write-Info "수동 설치: https://git-scm.com/download/win"
            }
        }
        if ($gitOk) {
            Refresh-Path
            $gv2 = git --version 2>$null
            if ($gv2) { Write-OK "Git 설치 완료: $gv2" }
            else { Write-WARN "Git 설치 후 터미널 재시작이 필요할 수 있습니다" }
        }
    }
}

# ============================================================
# STEP: Git 사용자 설정
# ============================================================
$step++
Write-Step $step $STEPS "Git 사용자 정보 설정"

$nameOk  = $s.GitUserName  -and $s.GitUserName.Trim()
$emailOk = $s.GitUserEmail -and $s.GitUserEmail.Trim()

if ($nameOk -and $emailOk) {
    Write-SKIP "Git 사용자 설정됨"
    Write-Info "이름:   $($s.GitUserName)"
    Write-Info "이메일: $($s.GitUserEmail)"
} else {
    Write-Info "Git 사용자 정보를 입력합니다."
    Write-Info "(GitHub에 등록된 이름과 이메일을 입력하세요)"
    Write-Host ""

    if ($DryRun) {
        if (-not $nameOk)  { Write-Plan "git config --global user.name  '이름 입력'" }
        if (-not $emailOk) { Write-Plan "git config --global user.email '이메일 입력'" }
        Write-Plan "git config --global init.defaultBranch main"
    } else {
        if (-not $nameOk) {
            $inp = Read-Host "  이름 입력 (예: Kim Minsu)"
            if ($inp.Trim()) { git config --global user.name $inp.Trim(); Write-OK "user.name = $($inp.Trim())" }
        }
        if (-not $emailOk) {
            $inp = Read-Host "  이메일 입력 (예: you@example.com)"
            if ($inp.Trim()) { git config --global user.email $inp.Trim(); Write-OK "user.email = $($inp.Trim())" }
        }
        git config --global init.defaultBranch main
        Write-OK "init.defaultBranch = main"
    }
}

# ============================================================
# STEP: Claude Code 설치
# ============================================================
$step++
Write-Step $step $STEPS "Claude Code 설치"

if ($s.ClaudeWinInstalled) {
    Write-SKIP "Claude Code 이미 설치됨: $($s.ClaudeWinVersion)"
} else {
    Write-Info "npm으로 @anthropic-ai/claude-code 설치 중..."
    if ($DryRun) {
        Write-Plan "npm install -g @anthropic-ai/claude-code"
    } else {
        try {
            npm install -g @anthropic-ai/claude-code
            Refresh-Path
            $cv2 = claude --version 2>$null
            if ($cv2) { Write-OK "Claude Code 설치 완료: $cv2" }
            else { Write-WARN "설치 완료. 새 터미널에서 'claude --version' 으로 확인하세요." }
        } catch {
            Write-ERR "설치 실패: $_"
            Write-Info "Node.js가 정상 설치됐는지 확인 후 재시도하세요."
        }
    }
}

# ============================================================
# STEP: SSH 키 설정 및 GitHub 연동
# ============================================================
$step++
Write-Step $step $STEPS "SSH 키 설정 및 GitHub 연동"

$sshDir = $s.SshDir
if (-not (Test-Path $sshDir) -and -not $DryRun) {
    New-Item -ItemType Directory -Path $sshDir -Force | Out-Null
}

if ($s.SshPrivateKeys.Count -gt 0) {
    # ── 기존 키 존재: ACL 보정 및 SSH config 확인 ─────────────
    Write-OK "SSH 개인키 발견: $($s.SshPrivateKeys -join ', ')"
    Write-Info "Windows OpenSSH용 ACL 권한을 보정합니다..."

    if ($DryRun) {
        foreach ($k in $s.SshPrivateKeys) {
            Write-Plan "icacls `"$sshDir\$k`" /inheritance:r /grant:r `"$($env:USERNAME):(F)`""
        }
    } else {
        foreach ($k in $s.SshPrivateKeys) {
            $kp = Join-Path $sshDir $k
            icacls $kp /inheritance:r 2>$null | Out-Null
            icacls $kp /grant:r "$($env:USERNAME):(F)" 2>$null | Out-Null
            Write-OK "권한 잠금 완료: $k"
        }
    }

    # SSH config에 GitHub 항목이 없으면 추가
    if (-not $s.SshGithubConfigured) {
        $preferKey = ($s.SshPrivateKeys | Where-Object { $_ -match "ed25519|rsa|github" } | Select-Object -First 1)
        if (-not $preferKey) { $preferKey = $s.SshPrivateKeys[0] }

        $cfgEntry = @"

Host github.com
  HostName github.com
  User git
  IdentityFile ~/.ssh/$preferKey
  AddKeysToAgent yes
"@
        if ($DryRun) {
            Write-Plan "SSH config에 GitHub 항목 추가 (키: $preferKey)"
        } else {
            Add-Content -Path "$sshDir\config" -Value $cfgEntry -Encoding UTF8
            Write-OK "SSH config에 GitHub 항목 추가됨 (키: $preferKey)"
        }
    } else {
        Write-SKIP "SSH config에 GitHub 설정 이미 있음"
    }

} else {
    # ── 키 없음: 새 ed25519 키 생성 ──────────────────────────
    Write-Info "SSH 키가 없습니다. 새 ed25519 키를 생성합니다."

    $gitEmail = $s.GitUserEmail
    if (-not $gitEmail -or -not $gitEmail.Trim()) {
        if ($DryRun) {
            $gitEmail = "your@email.com"
            Write-Plan "사용자에게 이메일 입력 요청"
        } else {
            $gitEmail = Read-Host "  GitHub 등록 이메일 입력 (SSH 키 코멘트)"
        }
    }

    $keyFile = Join-Path $sshDir "github_key"

    if ($DryRun) {
        Write-Plan "ssh-keygen -t ed25519 -C `"$gitEmail`" -f `"$keyFile`" -N `"`""
        Write-Plan "ACL 권한 보정"
        Write-Plan "SSH config 작성"
        Write-Plan "공개키를 표시하고 GitHub 등록 안내"
    } else {
        # 키 생성
        ssh-keygen -t ed25519 -C "$gitEmail" -f "$keyFile" -N ""
        Write-OK "SSH 키 생성됨: $keyFile"

        # ACL 보정
        icacls $keyFile /inheritance:r 2>$null | Out-Null
        icacls $keyFile /grant:r "$($env:USERNAME):(F)" 2>$null | Out-Null
        Write-OK "ACL 권한 보정 완료"

        # SSH config 작성
        $cfgContent = @"
Host github.com
  HostName github.com
  User git
  IdentityFile ~/.ssh/github_key
  AddKeysToAgent yes
"@
        Set-Content -Path "$sshDir\config" -Value $cfgContent -Encoding UTF8
        Write-OK "SSH config 작성 완료"

        # 공개키 표시 및 등록 안내
        $pubKey = Get-Content "$keyFile.pub" -ErrorAction SilentlyContinue
        Write-Host ""
        Write-Host "  +--------------------------------------------------+" -ForegroundColor Cyan
        Write-Host "  |  아래 공개키를 GitHub에 등록해야 합니다           |" -ForegroundColor Cyan
        Write-Host "  +--------------------------------------------------+" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "  $pubKey" -ForegroundColor Cyan
        Write-Host ""

        Show-UserAction "GitHub SSH 공개키 등록" "위 공개키를 복사하여 GitHub에 등록하세요:" @(
            "위 공개키 전체를 마우스로 선택하여 복사 (Ctrl+C)"
            "브라우저에서 github.com 로그인"
            "오른쪽 위 프로필 → Settings"
            "왼쪽 메뉴 → SSH and GPG keys"
            "[New SSH key] 버튼 클릭"
            "Title: 이 PC 이름 (예: tresor-desktop)"
            "Key 란에 복사한 공개키 붙여넣기 (Ctrl+V)"
            "[Add SSH key] 클릭하여 저장"
        )

        $s.SshPrivateKeys = @("github_key")
    }
}

# ── GitHub SSH 연결 테스트 ───────────────────────────────────
Write-Info "GitHub SSH 연결 테스트..."
if ($DryRun) {
    Write-Plan "ssh -o StrictHostKeyChecking=accept-new -T git@github.com"
} else {
    $sshTest = & ssh -o StrictHostKeyChecking=accept-new -T git@github.com 2>&1 | Out-String
    if ($sshTest -match "successfully authenticated|Hi ") {
        Write-OK "GitHub SSH 연결 성공!"
        Write-Info $sshTest.Trim()
    } else {
        Write-WARN "SSH 테스트 결과: $($sshTest.Trim())"
        Write-Info "공개키가 GitHub에 등록됐는지 확인 후 새 터미널에서 재시도하세요:"
        Write-Info "  ssh -T git@github.com"
    }
}

# ============================================================
# STEP: 프로젝트 폴더 생성
# ============================================================
$step++
Write-Step $step $STEPS "작업 폴더 생성"

if (Test-Path $s.ProjectDir) {
    Write-SKIP "이미 존재: $($s.ProjectDir)"
} else {
    if ($DryRun) {
        Write-Plan "New-Item -ItemType Directory -Path `"$($s.ProjectDir)`""
    } else {
        New-Item -ItemType Directory -Path $s.ProjectDir -Force | Out-Null
        Write-OK "폴더 생성됨: $($s.ProjectDir)"
    }
}

# ============================================================
# STEP: Claude Code 로그인 안내
# ============================================================
$step++
Write-Step $step $STEPS "Claude Code 계정 연결 (Anthropic 로그인)"

Write-Host ""
Write-Host "  Claude Code 로그인은 자동화가 불가능합니다." -ForegroundColor White
Write-Host "  아래 안내에 따라 직접 로그인하세요." -ForegroundColor White
Write-Host ""

Show-UserAction "Claude Code 계정 로그인" "" @(
    "이 창을 그대로 두고, Windows Terminal 또는 PowerShell 창을 새로 여세요"
    "새 터미널에서 다음을 입력: claude"
    "색상 테마 선택 화면 → 원하는 테마 선택 (화살표 + Enter)"
    "[Claude account with subscription] 선택"
    "터미널에 브라우저 URL이 표시됩니다"
    "그 URL을 Windows 브라우저(Chrome/Edge)에 복사하여 접속"
    "Anthropic 계정으로 로그인 (구독 계정 필요)"
    "브라우저에 표시된 숫자 코드를 터미널에 붙여넣기"
    "Claude Code 실행 확인 후 /quit 명령으로 종료"
    "이 창으로 돌아와 Enter 키를 누르세요"
)

# ============================================================
# STEP: Claude Desktop 설치 및 MCP 설정
# ============================================================
$step++
Write-Step $step $STEPS "Claude Desktop 설치 및 MCP Filesystem 설정"

# ── Claude Desktop 설치 확인 ────────────────────────────────
if (-not $s.ClaudeDesktop) {
    Write-Host ""
    Write-WARN "Claude Desktop이 설치되지 않았습니다."
    Write-Host ""
    Show-UserAction "Claude Desktop 설치" "공식 버전으로 설치하세요 (Microsoft Store 버전은 에이전트 기능 미지원):" @(
        "Windows 설정 → 시스템 → 개발자용 → 개발자 모드: 켜기"
        "Windows 설정 → 앱 → 고급 앱 설정 → 앱 가져올 위치: 어디서나"
        "브라우저에서 claude.ai/download 접속"
        "[Download for Windows] 클릭"
        "다운로드된 Claude Setup.exe 우클릭 → [관리자 권한으로 실행]"
        "설치 완료 후 시작 메뉴에서 Claude 아이콘을 찾아 실행 확인"
        "이 창으로 돌아와 Enter 키를 누르세요"
    )
} else {
    Write-SKIP "Claude Desktop 이미 설치됨"
}

# ── MCP Filesystem 설정 (Windows native 방식) ───────────────
Write-Info "MCP Filesystem 설정 중 (Windows native 모드)..."
Write-Info "경로: $($s.ProjectDir)"

if ($s.McpFilesystem) {
    Write-SKIP "MCP filesystem 이미 설정됨"
} else {
    $mcpDir = Split-Path $s.McpConfigPath -Parent

    if ($DryRun) {
        Write-Plan "claude_desktop_config.json에 filesystem MCP 추가"
        Write-Plan "  command: npx"
        Write-Plan "  args: -y @modelcontextprotocol/server-filesystem `"$($s.ProjectDir)`""
    } else {
        # 기존 설정 읽기
        $cfg = $null
        if (Test-Path $s.McpConfigPath) {
            try { $cfg = Get-Content $s.McpConfigPath -Raw | ConvertFrom-Json } catch { $cfg = $null }
        }
        if (-not $cfg) { $cfg = [PSCustomObject]@{} }
        if (-not ($cfg | Get-Member -Name "mcpServers" -MemberType NoteProperty)) {
            $cfg | Add-Member -NotePropertyName "mcpServers" -NotePropertyValue ([PSCustomObject]@{})
        }

        # Filesystem MCP 추가
        $fsMcp = [PSCustomObject]@{
            command = "npx"
            args    = @("-y", "@modelcontextprotocol/server-filesystem", $s.ProjectDir)
        }
        $cfg.mcpServers | Add-Member -NotePropertyName "filesystem" -NotePropertyValue $fsMcp -Force

        # 저장
        if (-not (Test-Path $mcpDir)) { New-Item -ItemType Directory -Path $mcpDir -Force | Out-Null }
        $cfg | ConvertTo-Json -Depth 10 | Set-Content $s.McpConfigPath -Encoding UTF8
        Write-OK "MCP filesystem 설정 완료: $($s.McpConfigPath)"
        Write-Info "적용을 위해 Claude Desktop을 완전히 재시작하세요:"
        Write-Info "  트레이 아이콘 우클릭 → Quit → 다시 실행"
        Write-Info "  Settings → Developer → filesystem: running 확인"
    }
}

# ============================================================
# STEP: GitHub MCP 설정 (선택)
# ============================================================
$step++
Write-Step $step $STEPS "GitHub MCP 설정 (선택 사항)"

if ($s.McpGithub) {
    Write-SKIP "GitHub MCP 이미 설정됨"
} else {
    Write-Host ""
    Write-Host "  GitHub MCP를 설정하면 Claude가 GitHub 저장소를" -ForegroundColor White
    Write-Host "  직접 읽고 쓸 수 있습니다. (선택 사항)" -ForegroundColor DarkGray
    Write-Host ""

    if ($DryRun) {
        Write-Plan "사용자에게 GitHub 토큰 입력 요청"
        Write-Plan "GITHUB_PERSONAL_ACCESS_TOKEN 환경변수 영구 등록 (User 범위)"
        Write-Plan "claude_desktop_config.json에 github MCP 추가"
        Write-Plan "claude mcp add github -- npx -y @modelcontextprotocol/server-github"
    } else {
        $doGh = Read-Host "  GitHub MCP를 설정하시겠습니까? (y/N)"
        if ($doGh -match "^[Yy]$") {
            Write-Host ""
            Write-Host "  GitHub Personal Access Token 발급 방법:" -ForegroundColor White
            Write-Host ""
            Write-Host "    1. github.com → 오른쪽 위 프로필 → Settings" -ForegroundColor White
            Write-Host "    2. 왼쪽 맨 아래 → Developer settings" -ForegroundColor White
            Write-Host "    3. Personal access tokens → Tokens (classic)" -ForegroundColor White
            Write-Host "    4. [Generate new token (classic)] 클릭" -ForegroundColor White
            Write-Host "    5. Note: Claude Code Token" -ForegroundColor White
            Write-Host "       Expiration: No expiration" -ForegroundColor White
            Write-Host "       권한 체크: repo / workflow / read:org" -ForegroundColor White
            Write-Host "    6. [Generate token] 클릭 → 토큰 복사 (지금만 보임!)" -ForegroundColor Yellow
            Write-Host ""

            $tok = Read-Host "  토큰 입력 (ghp_ 로 시작)"
            if ($tok -and $tok.Trim() -ne "") {
                $tok = $tok.Trim()

                # 환경변수 영구 등록
                [System.Environment]::SetEnvironmentVariable("GITHUB_PERSONAL_ACCESS_TOKEN", $tok, "User")
                $env:GITHUB_PERSONAL_ACCESS_TOKEN = $tok
                Write-OK "GITHUB_PERSONAL_ACCESS_TOKEN 환경변수 등록 완료"

                # claude_desktop_config.json 업데이트
                $cfg2 = $null
                if (Test-Path $s.McpConfigPath) {
                    try { $cfg2 = Get-Content $s.McpConfigPath -Raw | ConvertFrom-Json } catch { $cfg2 = $null }
                }
                if (-not $cfg2) { $cfg2 = [PSCustomObject]@{} }
                if (-not ($cfg2 | Get-Member -Name "mcpServers" -MemberType NoteProperty)) {
                    $cfg2 | Add-Member -NotePropertyName "mcpServers" -NotePropertyValue ([PSCustomObject]@{})
                }
                $ghMcp = [PSCustomObject]@{
                    command = "npx"
                    args    = @("-y", "@modelcontextprotocol/server-github")
                    env     = [PSCustomObject]@{ GITHUB_PERSONAL_ACCESS_TOKEN = $tok }
                }
                $cfg2.mcpServers | Add-Member -NotePropertyName "github" -NotePropertyValue $ghMcp -Force
                $cfg2 | ConvertTo-Json -Depth 10 | Set-Content $s.McpConfigPath -Encoding UTF8
                Write-OK "claude_desktop_config.json에 GitHub MCP 추가됨"

                # Claude Code에도 MCP 추가
                try {
                    & claude mcp add github -- npx -y @modelcontextprotocol/server-github 2>$null
                    Write-OK "Claude Code에 GitHub MCP 등록 완료"
                    Write-Info "확인: claude mcp list"
                } catch {
                    Write-WARN "Claude Code MCP 등록 실패 (claude가 PATH에 없을 수 있음)"
                    Write-Info "새 터미널에서 직접 실행:"
                    Write-Info "  claude mcp add github -- npx -y @modelcontextprotocol/server-github"
                }
            } else {
                Write-SKIP "토큰을 입력하지 않아 GitHub MCP 건너뜀"
            }
        } else {
            Write-SKIP "GitHub MCP 건너뜀 (나중에 claude mcp add 명령으로 추가 가능)"
        }
    }
}

# ============================================================
# 최종 상태 확인
# ============================================================
Write-Section "최종 상태 확인"
Write-Host ""

function Get-CheckStatus {
    param($condition, $okMsg, $failMsg = "확인 필요")
    if ($condition) { @{ Status = "OK"; Msg = $okMsg; Color = "Green" } }
    else            { @{ Status = "!!"; Msg = $failMsg; Color = "Yellow" } }
}

$checks = [ordered]@{}

# Node.js
$nv3 = node --version 2>$null
$checks["Node.js         "] = Get-CheckStatus ($nv3 -match "v\d+") "$nv3" "없음 - 재시작 후 확인"

# Git
$gv3 = git --version 2>$null
$checks["Git             "] = Get-CheckStatus ($gv3 -match "git") "$gv3" "없음"

# Git 사용자
$gn3  = git config --global user.name 2>$null
$ge3  = git config --global user.email 2>$null
$checks["Git 사용자      "] = Get-CheckStatus ($gn3 -and $ge3) "$gn3 / $ge3" "미설정"

# Claude Code
$cv3 = claude --version 2>$null
$checks["Claude Code     "] = Get-CheckStatus ($cv3) "$cv3" "없음 - 재시작 후 확인"

# SSH 키
$sk3 = if (Test-Path $sshDir) {
    @(Get-ChildItem $sshDir -File -EA SilentlyContinue | Where-Object {
        $_.Extension -ne ".pub" -and $_.Name -notin @("known_hosts","known_hosts.old","config","authorized_keys")
    }).Count
} else { 0 }
$checks["SSH 키          "] = Get-CheckStatus ($sk3 -gt 0) "$sk3 개 발견" "없음"

# Claude Desktop
$cd3 = Get-AppxPackage -Name "*Claude*" -ErrorAction SilentlyContinue
$checks["Claude Desktop  "] = Get-CheckStatus ($cd3) "설치됨" "미설치 (선택사항)"

# MCP 설정
$mp3 = Test-Path $s.McpConfigPath
$checks["MCP 설정 파일   "] = Get-CheckStatus $mp3 "$($s.McpConfigPath)" "없음"

# GitHub Token
$gt3 = [System.Environment]::GetEnvironmentVariable("GITHUB_PERSONAL_ACCESS_TOKEN","User")
$checks["GitHub Token    "] = Get-CheckStatus ($gt3) "설정됨" "미설정 (선택사항)"

foreach ($k in $checks.Keys) {
    $c = $checks[$k]
    $color = if ($c.Msg -match "선택사항") { "DarkGray" } else { $c.Color }
    Write-Host "    [$($c.Status)] $k $($c.Msg)" -ForegroundColor $color
}

# ── 다음 단계 안내 ───────────────────────────────────────────
Write-Host ""
Write-Host "  ============================================================" -ForegroundColor DarkCyan
Write-Host "  설치 완료! 다음 작업을 순서대로 확인하세요:" -ForegroundColor Cyan
Write-Host "  ============================================================" -ForegroundColor DarkCyan
Write-Host ""
Write-Host "  1. 새 터미널 열기" -ForegroundColor White
Write-Host "     → 명령: claude" -ForegroundColor DarkGray
Write-Host "       (첫 실행 시 위에서 로그인 안 했다면 로그인 진행)" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  2. GitHub SSH 연결 확인" -ForegroundColor White
Write-Host "     → 명령: ssh -T git@github.com" -ForegroundColor DarkGray
Write-Host "       성공 시: Hi 아이디! You've successfully authenticated." -ForegroundColor DarkGray
Write-Host ""
Write-Host "  3. Claude Desktop 재시작 (MCP 적용)" -ForegroundColor White
Write-Host "     → 트레이 아이콘(^) 우클릭 → Quit → 다시 실행" -ForegroundColor DarkGray
Write-Host "     → Settings → Developer → filesystem: running 확인" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  4. 프로젝트 폴더: $($s.ProjectDir)" -ForegroundColor White
Write-Host "     → 여기서 Claude Code 작업을 시작하세요" -ForegroundColor DarkGray
Write-Host ""
if ($DryRun) {
    Write-Host "  [시뮬레이션 완료] 실제 설치: setup.bat 실행" -ForegroundColor Magenta
} else {
    Write-Host "  로그 파일: $LogFile" -ForegroundColor DarkGray
    Write-Log "========== 설치 완료 =========="
}
Write-Host ""
