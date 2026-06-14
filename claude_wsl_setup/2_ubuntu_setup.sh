#!/bin/bash

# ========================================
#  Claude Code Ubuntu 자동 설치 스크립트
#  - 이미 설치된 항목은 자동 건너뜀
#  - 입력 필요 시 안내 후 대기
# ========================================

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

# 출력 함수
ok()    { echo -e "${GREEN}✅ $1${NC}"; }
skip()  { echo -e "${CYAN}⏭️  $1 → 건너뜀${NC}"; }
info()  { echo -e "${BLUE}ℹ️  $1${NC}"; }
warn()  { echo -e "${YELLOW}⚠️  $1${NC}"; }
err()   { echo -e "${RED}❌ $1${NC}"; }
input() { echo -e "${YELLOW}📝 $1${NC}"; }
step()  { echo -e "\n${BOLD}${BLUE}━━━ STEP $1: $2 ━━━${NC}"; }
divider(){ echo -e "${BLUE}────────────────────────────────────────${NC}"; }

# nvm 로드 함수
load_nvm() {
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
}

# .bashrc에 저장된 토큰 로드 함수
# 주의: source ~/.bashrc 는 비대화형 셸에서 동작하지 않음 —
# Ubuntu 기본 .bashrc 상단의 가드(case $- in *i*)... return)가
# 토큰 export 줄에 도달하기 전에 source를 끝내버림
load_token() {
    [ -n "$GITHUB_PERSONAL_ACCESS_TOKEN" ] && return 0
    [ -f ~/.bashrc ] || return 0
    local line
    line=$(grep "^export GITHUB_PERSONAL_ACCESS_TOKEN=" ~/.bashrc 2>/dev/null | tail -1)
    [ -n "$line" ] && export GITHUB_PERSONAL_ACCESS_TOKEN="${line#*=}"
    return 0
}

# ----------------------------------------
# 시작 화면
# ----------------------------------------
clear
echo ""
echo -e "${BOLD}╔══════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║   Claude Code 환경 자동 설치 (Ubuntu)    ║${NC}"
echo -e "${BOLD}║   이미 설치된 항목은 자동으로 건너뜁니다 ║${NC}"
echo -e "${BOLD}╚══════════════════════════════════════════╝${NC}"
echo ""

# 진행 상태 요약 먼저 표시
echo -e "${BOLD}📋 설치 항목 사전 점검 중...${NC}"
divider

# 각 항목 점검
load_nvm

S1=""; S2=""; S3=""; S4=""; S5=""; S6=""; S7=""; S8=""; S9=""; S10=""; S11=""; S12=""

# 패키지 업데이트: 마지막 업데이트 시간으로 판단 (7일 이내면 건너뜀)
if [ -f /var/cache/apt/pkgcache.bin ]; then
    LAST_UPDATE=$(stat -c %Y /var/cache/apt/pkgcache.bin 2>/dev/null)
    NOW=$(date +%s)
    DIFF=$(( (NOW - LAST_UPDATE) / 86400 ))
    [ "$DIFF" -lt 7 ] && S1="DONE"
fi

# curl, git 설치 여부
command -v curl &>/dev/null && command -v git &>/dev/null && S2="DONE"

# nvm 설치 여부
[ -d "$HOME/.nvm" ] && S3="DONE"

# Node.js 22 설치 여부
NODE_VER=$(node --version 2>/dev/null)
[[ "$NODE_VER" == v22* ]] && S4="DONE"

# Claude Code 설치 여부
command -v claude &>/dev/null && S5="DONE"

# Git 설정 여부
GIT_NAME=$(git config --global user.name 2>/dev/null)
GIT_EMAIL=$(git config --global user.email 2>/dev/null)
[ -n "$GIT_NAME" ] && [ -n "$GIT_EMAIL" ] && S6="DONE"

# GitHub CLI 설치 여부
command -v gh &>/dev/null && S7="DONE"

# GitHub 로그인 여부
gh auth status &>/dev/null && S8="DONE"

# GitHub Token 설정 여부 (.bashrc에 저장된 토큰도 인식)
load_token
[ -n "$GITHUB_PERSONAL_ACCESS_TOKEN" ] && S9="DONE"

# 작업 폴더 존재 여부
[ -d "$HOME/AI/projects" ] && S10="DONE"

# MCP Filesystem 캐시 여부
ls ~/.npm/_npx/*/node_modules/@modelcontextprotocol/server-filesystem/dist/index.js &>/dev/null && S11="DONE"

# GitHub MCP 설정 여부
claude mcp list 2>/dev/null | grep -q "github" && S12="DONE"

# SSH 키 여부 (선택 항목이므로 별도 표시)
SSH_DONE=""
[ -f ~/.ssh/github_key ] && SSH_DONE="DONE"

# 점검 결과 표시
check_mark() { [ "$1" == "DONE" ] && echo -e "${GREEN}✅${NC}" || echo -e "${YELLOW}🔲${NC}"; }

echo ""
echo -e "  $(check_mark $S1)  STEP  1: Ubuntu 패키지 업데이트"
echo -e "  $(check_mark $S2)  STEP  2: 필수 패키지 (curl, git)"
echo -e "  $(check_mark $S3)  STEP  3: nvm 설치"
echo -e "  $(check_mark $S4)  STEP  4: Node.js 22"
echo -e "  $(check_mark $S5)  STEP  5: Claude Code"
echo -e "  $(check_mark $S6)  STEP  6: Git 사용자 설정  $([ -z "$S6" ] && echo "(📝 입력 필요)")"
echo -e "  $(check_mark $S7)  STEP  7: GitHub CLI"
echo -e "  $(check_mark $S8)  STEP  8: GitHub 로그인    $([ -z "$S8" ] && echo "(📝 입력 필요)")"
echo -e "  $(check_mark $S9)  STEP  9: GitHub Token     $([ -z "$S9" ] && echo "(📝 입력 필요)")"
echo -e "  $(check_mark $S10) STEP 10: 작업 폴더 생성"
echo -e "  $(check_mark $S11) STEP 11: MCP Filesystem 패키지"
echo -e "  $(check_mark $S12) STEP 12: GitHub MCP 설정"
echo -e "  $(check_mark $SSH_DONE) STEP 13: SSH 키 설정 (선택)"
echo ""

# 입력 필요 항목 안내
INPUT_NEEDED=0
[ -z "$S6" ] && INPUT_NEEDED=1
[ -z "$S8" ] && INPUT_NEEDED=1
[ -z "$S9" ] && INPUT_NEEDED=1

if [ "$INPUT_NEEDED" -eq 1 ]; then
    warn "📝 표시된 항목에서 입력이 필요합니다. 자동으로 멈추고 안내드립니다."
else
    info "모든 항목이 설치되어 있습니다. 변경이 필요한 항목만 확인합니다."
fi

echo ""
read -p "▶ 계속 진행할까요? (Y/n): " PROCEED
[[ "$PROCEED" =~ ^[Nn]$ ]] && echo "취소했습니다." && exit 0
echo ""

# ----------------------------------------
# STEP 1: 패키지 업데이트
# ----------------------------------------
step "1" "Ubuntu 패키지 업데이트"

if [ -n "$S1" ]; then
    skip "7일 이내 업데이트됨 (${DIFF}일 전)"
else
    info "패키지 목록 업데이트 중... (1-2분 소요)"
    sudo apt update -y && sudo apt upgrade -y
    ok "패키지 업데이트 완료"
fi

# ----------------------------------------
# STEP 2: 필수 패키지
# ----------------------------------------
step "2" "필수 패키지 설치 (curl, git)"

if [ -n "$S2" ]; then
    skip "curl, git 이미 설치됨"
else
    sudo apt install -y curl git
    ok "필수 패키지 설치 완료"
fi

# ----------------------------------------
# STEP 3: nvm 설치
# ----------------------------------------
step "3" "nvm 설치"

if [ -n "$S3" ]; then
    skip "nvm 이미 설치됨"
else
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash

    # .bashrc 등록 (.bashrc가 아직 없는 계정도 있으므로 에러 숨김)
    if ! grep -q "NVM_DIR" ~/.bashrc 2>/dev/null; then
        echo 'export NVM_DIR="$HOME/.nvm"' >> ~/.bashrc
        echo '[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"' >> ~/.bashrc
    fi
    ok "nvm 설치 완료"
fi

load_nvm

# ----------------------------------------
# STEP 4: Node.js 22
# ----------------------------------------
step "4" "Node.js 22 설치"

if [ -n "$S4" ]; then
    skip "Node.js 이미 설치됨 ($NODE_VER)"
else
    nvm install 22
    nvm use 22
    nvm alias default 22
    ok "Node.js 설치 완료 → $(node --version)"
fi

# ----------------------------------------
# STEP 5: Claude Code
# ----------------------------------------
step "5" "Claude Code 설치"

if [ -n "$S5" ]; then
    skip "Claude Code 이미 설치됨 → $(claude --version 2>/dev/null)"
else
    npm install -g @anthropic-ai/claude-code
    ok "Claude Code 설치 완료 → $(claude --version 2>/dev/null)"
fi

# ----------------------------------------
# STEP 6: Git 사용자 설정 (입력 필요)
# ----------------------------------------
step "6" "Git 사용자 설정"

if [ -n "$S6" ]; then
    skip "Git 이미 설정됨"
    info "현재 설정 → 이름: $GIT_NAME / 이메일: $GIT_EMAIL"
    echo ""
    read -p "  변경하시겠어요? (y/N): " CHANGE_GIT
    if [[ "$CHANGE_GIT" =~ ^[Yy]$ ]]; then
        S6=""
    fi
fi

if [ -z "$S6" ]; then
    echo ""
    divider
    input "GitHub 계정 정보를 입력해주세요."
    info "github.com 우측 상단 프로필에서 확인 가능합니다."
    divider
    echo ""
    while true; do
        read -p "  GitHub 이름 입력: " GIT_NAME
        [ -n "$GIT_NAME" ] && break
        warn "이름을 입력해주세요."
    done
    while true; do
        read -p "  GitHub 이메일 입력: " GIT_EMAIL
        [ -n "$GIT_EMAIL" ] && break
        warn "이메일을 입력해주세요."
    done
    git config --global user.name "$GIT_NAME"
    git config --global user.email "$GIT_EMAIL"
    git config --global init.defaultBranch main
    ok "Git 설정 완료 → $GIT_NAME / $GIT_EMAIL"
fi

# ----------------------------------------
# STEP 7: GitHub CLI 설치
# ----------------------------------------
step "7" "GitHub CLI 설치"

if [ -n "$S7" ]; then
    skip "GitHub CLI 이미 설치됨 → $(gh --version 2>/dev/null | head -1)"
else
    sudo apt install -y gh
    ok "GitHub CLI 설치 완료"
fi

# ----------------------------------------
# STEP 8: GitHub 로그인 (입력 필요)
# ----------------------------------------
step "8" "GitHub 로그인"

if [ -n "$S8" ]; then
    skip "GitHub 이미 로그인됨"
    gh auth status 2>/dev/null | grep "Logged in"
else
    echo ""
    divider
    input "GitHub 로그인이 필요합니다."
    warn "WSL 환경에서는 브라우저가 자동으로 열리지 않아요!"
    info "아래 순서로 진행해주세요:"
    echo ""
    echo -e "  ${BOLD}1.${NC} 아래 로그인 선택 순서를 따라주세요:"
    echo -e "     → GitHub.com"
    echo -e "     → HTTPS"
    echo -e "     → Yes"
    echo -e "     → Login with a web browser"
    echo ""
    echo -e "  ${BOLD}2.${NC} 8자리 코드가 표시되면 메모해두세요"
    echo ""
    echo -e "  ${BOLD}3.${NC} Windows 브라우저 주소창에 입력:"
    echo -e "     ${CYAN}https://github.com/login/device${NC}"
    echo ""
    echo -e "  ${BOLD}4.${NC} 코드 입력 → Authorize 클릭"
    divider
    echo ""
    read -p "  준비됐으면 Enter를 눌러 로그인을 시작합니다..."
    echo ""
    gh auth login
    ok "GitHub 로그인 완료"
fi

# ----------------------------------------
# STEP 9: GitHub Personal Access Token (입력 필요)
# ----------------------------------------
step "9" "GitHub Personal Access Token 설정"

# .bashrc에서 토큰 다시 로드 (source는 비대화형 가드에 막히므로 load_token 사용)
load_token

if [ -n "$GITHUB_PERSONAL_ACCESS_TOKEN" ]; then
    skip "Token 이미 설정됨"
else
    echo ""
    divider
    input "GitHub Personal Access Token이 필요합니다."
    info "아직 없다면 아래 순서로 발급해주세요:"
    echo ""
    echo -e "  ${BOLD}1.${NC} Windows 브라우저에서 접속:"
    echo -e "     ${CYAN}https://github.com/settings/tokens/new${NC}"
    echo ""
    echo -e "  ${BOLD}2.${NC} 아래처럼 입력:"
    echo -e "     Note: Claude Code Token"
    echo -e "     Expiration: No expiration"
    echo -e "     권한 체크: ☑ repo  ☑ workflow  ☑ read:org"
    echo ""
    echo -e "  ${BOLD}3.${NC} Generate token 클릭 → ghp_로 시작하는 토큰 복사"
    echo ""
    warn "토큰은 지금만 보입니다! 반드시 복사해두세요."
    divider
    echo ""
    read -p "  토큰을 입력하세요 (건너뛰려면 Enter): " GH_TOKEN
    if [ -n "$GH_TOKEN" ]; then
        # 기존 토큰 항목 제거 후 새로 추가
        sed -i '/GITHUB_PERSONAL_ACCESS_TOKEN/d' ~/.bashrc
        echo "export GITHUB_PERSONAL_ACCESS_TOKEN=$GH_TOKEN" >> ~/.bashrc
        export GITHUB_PERSONAL_ACCESS_TOKEN=$GH_TOKEN
        ok "Token 저장 완료"
    else
        warn "Token 건너뜀 → GitHub MCP는 나중에 수동으로 설정 가능"
        info "설정 방법: echo 'export GITHUB_PERSONAL_ACCESS_TOKEN=토큰' >> ~/.bashrc"
    fi
fi

# ----------------------------------------
# STEP 10: 작업 폴더 생성
# ----------------------------------------
step "10" "작업 폴더 생성"

if [ -n "$S10" ]; then
    skip "작업 폴더 이미 존재함 → ~/AI/projects"
else
    mkdir -p ~/AI/projects
    ok "작업 폴더 생성 완료 → ~/AI/projects"
fi

# ----------------------------------------
# STEP 11: MCP Filesystem 패키지
# ----------------------------------------
step "11" "MCP Filesystem 패키지 확인"

if [ -n "$S11" ]; then
    skip "MCP Filesystem 패키지 이미 다운로드됨"
else
    info "패키지 다운로드 중..."
    npx -y @modelcontextprotocol/server-filesystem ~/AI/projects &
    MCP_PID=$!
    sleep 4
    kill $MCP_PID 2>/dev/null
    ok "MCP Filesystem 패키지 다운로드 완료"
fi

# ----------------------------------------
# STEP 12: GitHub MCP 설정
# ----------------------------------------
step "12" "GitHub MCP 설정"

if [ -n "$S12" ]; then
    skip "GitHub MCP 이미 설정됨"
else
    load_token
    if [ -n "$GITHUB_PERSONAL_ACCESS_TOKEN" ]; then
        claude mcp add github -- npx -y @modelcontextprotocol/server-github 2>/dev/null
        ok "GitHub MCP 추가 완료"
    else
        warn "Token이 없어서 GitHub MCP 건너뜀"
        info "Token 설정 후 실행: claude mcp add github -- npx -y @modelcontextprotocol/server-github"
    fi
fi

# ----------------------------------------
# STEP 13: SSH 키 설정 (선택)
# ----------------------------------------
step "13" "SSH 키 설정 (선택사항)"

if [ -n "$SSH_DONE" ]; then
    skip "SSH 키 이미 설정됨 (~/.ssh/github_key)"
else
    echo ""
    info "SSH 키를 설정하면 비밀번호 없이 GitHub push/pull이 가능합니다."
    read -p "  SSH 키를 생성하시겠어요? (y/N): " CREATE_SSH
    if [[ "$CREATE_SSH" =~ ^[Yy]$ ]]; then
        CURRENT_EMAIL=$(git config --global user.email)

        # ssh-keygen은 ~/.ssh 폴더가 없으면 실패하므로 반드시 먼저 생성
        mkdir -p ~/.ssh
        chmod 700 ~/.ssh
        if ! ssh-keygen -t ed25519 -C "$CURRENT_EMAIL" -f ~/.ssh/github_key -N ""; then
            err "SSH 키 생성 실패 — 아래 명령으로 수동 생성할 수 있습니다:"
            info "ssh-keygen -t ed25519 -C \"$CURRENT_EMAIL\" -f ~/.ssh/github_key -N \"\""
        else
        chmod 600 ~/.ssh/github_key

        # SSH config 설정
        if ! grep -q "github_key" ~/.ssh/config 2>/dev/null; then
            cat >> ~/.ssh/config << 'EOF'
Host github.com
  HostName github.com
  User git
  IdentityFile ~/.ssh/github_key
  AddKeysToAgent yes
EOF
            chmod 600 ~/.ssh/config
        fi

        ok "SSH 키 생성 완료"
        echo ""
        divider
        input "아래 공개키를 GitHub에 등록해주세요."
        echo ""
        echo -e "  ${BOLD}1.${NC} 브라우저에서 접속:"
        echo -e "     ${CYAN}https://github.com/settings/ssh/new${NC}"
        echo -e "  ${BOLD}2.${NC} Title: Desktop-WSL 입력"
        echo -e "  ${BOLD}3.${NC} Key에 아래 내용 붙여넣기:"
        echo ""
        echo -e "${YELLOW}────── 공개키 복사 시작 ──────${NC}"
        cat ~/.ssh/github_key.pub
        echo -e "${YELLOW}────── 공개키 복사 끝 ──────${NC}"
        echo ""
        read -p "  GitHub에 등록 완료 후 Enter..."

        # 연결 테스트
        info "SSH 연결 테스트 중..."
        ssh_result=$(ssh -T git@github.com -o StrictHostKeyChecking=accept-new 2>&1)
        if echo "$ssh_result" | grep -q "successfully"; then
            ok "SSH 연결 성공!"
        else
            warn "SSH 연결 결과: $ssh_result"
        fi
        fi
    else
        info "SSH 설정 건너뜀 (HTTPS 방식 사용)"
    fi
fi

# ----------------------------------------
# 최종 결과 요약
# ----------------------------------------
load_nvm
source ~/.bashrc 2>/dev/null || true

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║           ✅ 설치 완료 요약              ║${NC}"
echo -e "${BOLD}╠══════════════════════════════════════════╣${NC}"

# 각 항목 상태 확인
node_v=$(node --version 2>/dev/null || echo "❌ 미설치")
npm_v=$(npm --version 2>/dev/null || echo "❌ 미설치")
claude_v=$(claude --version 2>/dev/null || echo "❌ 미설치")
git_v=$(git --version 2>/dev/null | awk '{print $3}' || echo "❌ 미설치")
gh_v=$(gh --version 2>/dev/null | head -1 | awk '{print $3}' || echo "❌ 미설치")
git_name=$(git config --global user.name 2>/dev/null || echo "❌ 미설정")
git_email=$(git config --global user.email 2>/dev/null || echo "❌ 미설정")
token_status=$([ -n "$GITHUB_PERSONAL_ACCESS_TOKEN" ] && echo "✅ 설정됨" || echo "⚠️ 미설정")
mcp_status=$(claude mcp list 2>/dev/null | grep -q "github" && echo "✅ 연결됨" || echo "⚠️ 미설정")
ssh_status=$([ -f ~/.ssh/github_key ] && echo "✅ 설정됨" || echo "⏭️  건너뜀")

printf "║  %-10s : %-28s ║\n" "Node.js" "$node_v"
printf "║  %-10s : %-28s ║\n" "npm" "$npm_v"
printf "║  %-10s : %-28s ║\n" "Claude" "$claude_v"
printf "║  %-10s : %-28s ║\n" "Git" "$git_v"
printf "║  %-10s : %-28s ║\n" "gh CLI" "$gh_v"
printf "║  %-10s : %-28s ║\n" "Git 이름" "$git_name"
printf "║  %-10s : %-28s ║\n" "Git 이메일" "$git_email"
printf "║  %-10s : %-28s ║\n" "GH Token" "$token_status"
printf "║  %-10s : %-28s ║\n" "GitHub MCP" "$mcp_status"
printf "║  %-10s : %-28s ║\n" "SSH 키" "$ssh_status"
echo -e "${BOLD}╠══════════════════════════════════════════╣${NC}"
echo -e "${BOLD}║  다음 단계:                              ║${NC}"
echo -e "${BOLD}║  Windows에서 3_mcp_setup.bat 실행        ║${NC}"
echo -e "${BOLD}╚══════════════════════════════════════════╝${NC}"
echo ""
