#!/usr/bin/env bash
# ============================================================
# WSL Claude Code 제거 및 SSH 키 Windows 이관 스크립트
# 사용: wsl bash /mnt/d/AI/oneshot_claude_setup/wsl_cleanup.sh
# ============================================================

set -e

echo ""
echo "=== WSL Claude/Codex 정리 시작 ==="
echo ""
echo "이 스크립트는 다음 작업을 수행합니다:"
echo "  1. SSH 키를 WSL에서 Windows로 복사"
echo "  2. Claude Code npm 패키지 제거"
echo "  3. Codex 바이너리 제거"
echo "  4. Claude 설정/데이터 삭제 여부 확인"
echo ""

# ── SSH 키 Windows 이관 (제거보다 먼저 수행) ─────────────────
echo "[1/4] SSH 키 Windows 이관 중..."

WIN_USER=$(powershell.exe -NoProfile -Command 'Write-Output $env:USERNAME' 2>/dev/null | tr -d '\r')

if [ -n "$WIN_USER" ] && [ -d "/mnt/c/Users/$WIN_USER" ]; then
    WIN_SSH="/mnt/c/Users/$WIN_USER/.ssh"
    if [ -d "$HOME/.ssh" ] && ls "$HOME/.ssh/"* &>/dev/null; then
        mkdir -p "$WIN_SSH"
        copied=0
        skipped=0
        for f in "$HOME/.ssh"/*; do
            name=$(basename "$f")
            # 백업 파일 제외
            [[ "$name" == *.old ]] && continue
            # 디렉토리 제외
            [ -d "$f" ] && continue
            if [ -f "$WIN_SSH/$name" ]; then
                echo "      건너뜀(이미 존재): $name"
                skipped=$((skipped+1))
            else
                cp "$f" "$WIN_SSH/$name"
                echo "      복사됨: $name"
                copied=$((copied+1))
            fi
        done
        echo "      완료 - 복사: ${copied}개, 건너뜀: ${skipped}개"
        echo "      대상: C:\\Users\\$WIN_USER\\.ssh"
        echo "      ※ 개인키 ACL 권한은 Windows 설치 스크립트에서 자동 보정됩니다"
    else
        echo "      ~/.ssh 에 이관할 파일 없음 - 건너뜀"
    fi
else
    echo "      [경고] Windows 사용자 폴더를 찾지 못했습니다"
    echo "             SSH 키를 수동으로 복사하세요:"
    echo "             cp -r ~/.ssh/* /mnt/c/Users/<사용자명>/.ssh/"
fi

# ── Claude Code npm 패키지 제거 ──────────────────────────────
echo ""
echo "[2/4] Claude Code npm 패키지 제거 중..."

if npm list -g @anthropic-ai/claude-code --depth=0 &>/dev/null; then
    if ! npm uninstall -g @anthropic-ai/claude-code 2>/dev/null; then
        # Claude Code 실행 중에 npm rename이 ENOTEMPTY로 실패할 경우 직접 삭제
        echo "      npm uninstall 실패 - 직접 삭제로 전환 (정상 상황)"
        NPM_ROOT=$(npm root -g 2>/dev/null)
        NPM_BIN=$(npm bin -g 2>/dev/null || dirname "$(command -v npm)")
        if [ -n "$NPM_ROOT" ]; then
            rm -rf "$NPM_ROOT/@anthropic-ai/claude-code" 2>/dev/null
            rm -rf "$NPM_ROOT/@anthropic-ai"/.claude-code-* 2>/dev/null
            rmdir  "$NPM_ROOT/@anthropic-ai" 2>/dev/null || true
        fi
        rm -f "$NPM_BIN/claude" 2>/dev/null || true
    fi
    echo "      Claude Code 제거 완료"
else
    echo "      Claude Code npm 패키지 없음 - 건너뜀"
fi

# ── Codex 제거 ──────────────────────────────────────────────
echo ""
echo "[3/4] Codex 제거 중..."

CODEX_PATHS=(
    "$HOME/.local/bin/codex"
    "/usr/local/bin/codex"
    "/usr/bin/codex"
)
codex_removed=0
for p in "${CODEX_PATHS[@]}"; do
    if [ -f "$p" ]; then
        rm -f "$p"
        echo "      삭제됨: $p"
        codex_removed=$((codex_removed+1))
    fi
done
if [ "$codex_removed" -eq 0 ]; then
    echo "      Codex 바이너리 없음 - 건너뜀"
fi

if npm list -g @openai/codex --depth=0 &>/dev/null; then
    npm uninstall -g @openai/codex 2>/dev/null || true
    echo "      npm @openai/codex 제거 완료"
fi

# ── Claude 설정/데이터 삭제 여부 ────────────────────────────
echo ""
echo "[4/4] Claude 설정 데이터 처리..."
echo ""
echo "  ~/.claude 폴더에는 다음이 포함됩니다:"
echo "  - 대화 히스토리"
echo "  - 메모리 (memory)"
echo "  - 개인 설정"
echo ""
read -r -p "  ~/.claude 폴더를 삭제하시겠습니까? (삭제 시 복구 불가) [y/N]: " confirm
echo ""

if [[ "$confirm" =~ ^[Yy]$ ]]; then
    rm -rf "$HOME/.claude"
    echo "      ~/.claude 삭제 완료"
else
    echo "      ~/.claude 보존 (건너뜀)"
    echo "      ※ Windows에서 Claude Code를 재설치해도 기존 히스토리는"
    echo "        WSL 환경에만 남습니다. Windows 버전은 새로 시작됩니다."
fi

# ── 결과 검증 ───────────────────────────────────────────────
echo ""
echo "=== 제거 결과 확인 ==="
echo ""
command -v claude &>/dev/null \
    && echo "  [경고] claude 명령어가 여전히 존재합니다" \
    || echo "  [OK]   claude 명령어 없음"

command -v codex &>/dev/null \
    && echo "  [경고] codex 명령어가 여전히 존재합니다" \
    || echo "  [OK]   codex 명령어 없음"

echo ""
echo "=== WSL 정리 완료 ==="
echo "Windows 설치 스크립트로 돌아갑니다..."
echo ""
