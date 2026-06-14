#!/bin/bash
# Scenario runner for 2_ubuntu_setup.sh
# - HOME is redirected to a fake folder so the real home is never touched
# - PATH contains ONLY the scenario mocks + whitelisted core utils, so
#   "not installed" really means not found, and mock apt/nvm/npm create
#   the mock binaries at install time (simulating state change)
#
# Scenarios:
#   U1  : fresh Ubuntu - nothing installed, full install path + SSH key
#   U2  : everything installed (token in env) - all steps skip
#   U2b : like U2 but token ONLY persisted in .bashrc - probes reload logic
#   U3  : user cancels at the first prompt
set -u
SCEN="${1:?usage: runner_sh.sh U1|U2|U2b|U3 < in_UX.txt}"
TESTDIR="$(cd "$(dirname "$0")" && pwd)"
export MOCKS_SRC="$TESTDIR/sh_mocks"
export SCEN_BIN="$TESTDIR/scen_bin_$SCEN"
export MOCK_CALLS="$TESTDIR/calls_$SCEN.log"
export REAL_GIT="$(command -v git)"
FAKE_HOME="$TESTDIR/home_$SCEN"

rm -rf "$SCEN_BIN" "$FAKE_HOME"
mkdir -p "$SCEN_BIN" "$FAKE_HOME"
: > "$MOCK_CALLS"

# whitelist of real core utils (built once)
SAFE_BIN="$TESTDIR/safe_bin"
if [ ! -d "$SAFE_BIN" ]; then
    mkdir -p "$SAFE_BIN"
    for c in bash sh env grep sed awk stat date mkdir cat head tail sleep ls \
             chmod rm cp mv ln dirname basename tee printf uname mktemp find \
             sort tr cut wc touch clear ssh-keygen; do
        p="$(command -v "$c" 2>/dev/null)" && ln -sf "$p" "$SAFE_BIN/$c"
    done
fi

# base mocks every Ubuntu has out of the box
cp "$MOCKS_SRC/sudo" "$MOCKS_SRC/apt" "$MOCKS_SRC/ssh" "$SCEN_BIN/"
chmod +x "$SCEN_BIN"/*

if [ "$SCEN" = "U2" ] || [ "$SCEN" = "U2b" ]; then
    # everything already installed
    cp "$MOCKS_SRC/curl" "$MOCKS_SRC/gh" "$MOCKS_SRC/claude" \
       "$MOCKS_SRC/node" "$MOCKS_SRC/npm" "$MOCKS_SRC/npx" "$SCEN_BIN/"
    ln -sf "$REAL_GIT" "$SCEN_BIN/git"
    chmod +x "$SCEN_BIN"/*
    mkdir -p "$FAKE_HOME/.nvm"
    cp "$MOCKS_SRC/nvm.sh" "$FAKE_HOME/.nvm/nvm.sh"
    HOME="$FAKE_HOME" "$REAL_GIT" config --global user.name "icaru"
    HOME="$FAKE_HOME" "$REAL_GIT" config --global user.email "icarusmook@gmail.com"
    touch "$FAKE_HOME/.gh_logged_in"
    mkdir -p "$FAKE_HOME/.ssh"; touch "$FAKE_HOME/.ssh/github_key"
    d="$FAKE_HOME/.npm/_npx/cafe01/node_modules/@modelcontextprotocol/server-filesystem/dist"
    mkdir -p "$d"; touch "$d/index.js"
    echo "github: npx -y @modelcontextprotocol/server-github (mock)" > "$FAKE_HOME/.claude_mcp_state"
    # realistic Ubuntu .bashrc: interactivity guard at top, token at bottom
    printf 'case $- in\n    *i*) ;;\n    *) return;;\nesac\nexport GITHUB_PERSONAL_ACCESS_TOKEN=ghp_persisted123\n' \
        > "$FAKE_HOME/.bashrc"
fi

export HOME="$FAKE_HOME"
export PATH="$SCEN_BIN:$SAFE_BIN"
export TERM=dumb
if [ "$SCEN" = "U2" ]; then
    export GITHUB_PERSONAL_ACCESS_TOKEN="ghp_envtoken123"
else
    unset GITHUB_PERSONAL_ACCESS_TOKEN
fi

bash "$TESTDIR/sandbox/2_ubuntu_setup.sh"
echo ""
echo "RUNNER_EXITCODE=$?"
