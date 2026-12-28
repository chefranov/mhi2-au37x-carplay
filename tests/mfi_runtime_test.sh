#!/bin/sh
# Verify that only the absent-chip marker exports the file identity to the
# wireless daemon/runtime process tree.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
RUNTIME=$ROOT/bin/wireless/hooks/wireless_si_runtime.sh
TMP=${TMPDIR:-/tmp}/mfi-runtime-test.$$
mkdir -p "$TMP/hooks" "$TMP/config"
trap 'rm -rf "$TMP"' 0 1 2 15
: > "$TMP/config/framework.json"
: > "$TMP/config/dio_manager.json"
: > "$TMP/wireless.env"
cat > "$TMP/hooks/wireless-daemon" <<'EOF'
#!/bin/sh
[ "${1:-}" = --check-config ] && exit 0
exit 0
EOF
cat > "$TMP/hooks/wireless_runtime" <<'EOF'
#!/bin/sh
env > "$MFI_TEST_OUT"
EOF
chmod 755 "$TMP/hooks/wireless-daemon" "$TMP/hooks/wireless_runtime"
export MFI_TEST_OUT=$TMP/runtime.env
unset CP_MFI_CERT_FILE CP_MFI_KEY_FILE

run_runtime() {
    H=$TMP/hooks CP_WIRELESS_LOG=- CP_ENV_FILE=$TMP/wireless.env \
        IPL_CONFIG_DIR=$TMP/config IPL_CONFIG_DIR_DIO_MANAGER=$TMP/config \
        sh "$RUNTIME"
}

run_runtime
! grep -q '^CP_MFI_CERT_FILE=' "$MFI_TEST_OUT"
! grep -q '^CP_MFI_KEY_FILE=' "$MFI_TEST_OUT"
echo 'ok: no marker leaves MFi environment untouched'

mkdir -p "$TMP/hooks/mfi"
: > "$TMP/hooks/mfi/active"
run_runtime
grep -q "^CP_MFI_CERT_FILE=$TMP/hooks/mfi/certificate.p7b$" "$MFI_TEST_OUT"
grep -q "^CP_MFI_KEY_FILE=$TMP/hooks/mfi/identity.pk8$" "$MFI_TEST_OUT"
echo 'ok: absent-chip marker exports the bundled identity'

echo 'all wireless runtime MFi tests passed'
