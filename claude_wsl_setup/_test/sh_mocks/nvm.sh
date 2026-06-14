# mock nvm.sh - sourced by load_nvm(); defines an nvm function
nvm() {
    echo "[nvm] $*" >> "${MOCK_CALLS:-/dev/null}"
    case "$1" in
        install)
            cp "$MOCKS_SRC/node" "$SCEN_BIN/node"
            cp "$MOCKS_SRC/npm"  "$SCEN_BIN/npm"
            cp "$MOCKS_SRC/npx"  "$SCEN_BIN/npx"
            chmod +x "$SCEN_BIN/node" "$SCEN_BIN/npm" "$SCEN_BIN/npx"
            echo "(mock) Node.js v22.17.0 installed"
            ;;
    esac
    return 0
}
