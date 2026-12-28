#!/bin/sh
# Host-side transition tests for the file-MFi JSON editor.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
TOOL=$ROOT/bin/wireless/mfi_file_config.sh
TMP=${TMPDIR:-/tmp}/mfi-file-config-test.$$
mkdir -p "$TMP"
trap 'rm -rf "$TMP"' 0 1 2 15
CFG=$TMP/smartphone_integrator.json
HOOK='LD_PRELOAD=/mnt/app/eso/hmi/lib/libcarplay_hook.so'
MFI='LD_PRELOAD=/mnt/app/eso/hmi/lib/libcarplay_hook.so:/mnt/app/eso/hmi/lib/libcarplay_mfi_file.so'
CERT='CP_MFI_CERT_FILE=/mnt/app/root/hooks/mfi/certificate.p7b'
KEY='CP_MFI_KEY_FILE=/mnt/app/root/hooks/mfi/identity.pk8'

fresh() {
    cat > "$CFG" <<EOF
{"other":{"envs":["LD_PRELOAD=/eso/lib/libsystemtime_hack.so"]},
 "carplay":{"envs":["LD_LIBRARY_PATH=/eso/lib", "IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production", "$HOOK"]}}
EOF
    cp "$CFG" "$TMP/fresh.json"
}

enabled() {
    cat > "$TMP/enabled.json" <<EOF
{"other":{"envs":["LD_PRELOAD=/eso/lib/libsystemtime_hack.so"]},
 "carplay":{"envs":["LD_LIBRARY_PATH=/eso/lib", "IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production", "$MFI", "$CERT", "$KEY"]}}
EOF
    cmp "$CFG" "$TMP/enabled.json"
}

# Fresh install / chip absent, then an idempotent reinstall.
fresh
sh "$TOOL" enable "$CFG"
enabled
cp "$CFG" "$TMP/once.json"
sh "$TOOL" enable "$CFG"
cmp "$CFG" "$TMP/once.json"
echo 'ok: fresh absent install and idempotent absent reinstall'

# Chip present and NO_WIRELESS_CARPLAY both take this disable path.
sh "$TOOL" disable "$CFG"
cmp "$CFG" "$TMP/fresh.json"
sh "$TOOL" disable "$CFG"
cmp "$CFG" "$TMP/fresh.json"
echo 'ok: present and wireless removal restore chefranov-only config'

# Upgrade the earlier standalone identity probe, which added only the env.
fresh
python3 - "$CFG" "$HOOK" "$CERT" "$KEY" <<'PY'
import sys
p, hook, cert, key = sys.argv[1:]
s = open(p).read().replace(hook, hook + '\", \"' + cert + '\", \"' + key)
open(p, 'w').write(s)
PY
sh "$TOOL" enable "$CFG"
enabled
sh "$TOOL" disable "$CFG"
cmp "$CFG" "$TMP/fresh.json"
echo 'ok: legacy identity-only upgrade and cleanup'

# Pretty-printed env array: chefranov's entry is still unique and sufficient.
cat > "$CFG" <<EOF
{
  "carplay": {
    "envs": [
      "IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production",
      "$HOOK"
    ]
  }
}
EOF
cp "$CFG" "$TMP/multiline.json"
sh "$TOOL" enable "$CFG"
grep -q "$MFI" "$CFG"
grep -q "$CERT" "$CFG"
grep -q "$KEY" "$CFG"
sh "$TOOL" disable "$CFG"
cmp "$CFG" "$TMP/multiline.json"
echo 'ok: multiline env array round trip'

# Missing chefranov hook is an error and never a partial edit.
cat > "$CFG" <<'EOF'
{"carplay":{"envs":["IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production"]}}
EOF
cp "$CFG" "$TMP/no-hook.json"
if sh "$TOOL" enable "$CFG" 2>/dev/null; then exit 1; fi
cmp "$CFG" "$TMP/no-hook.json"
echo 'ok: missing chefranov hook fails without changes'

# An unfamiliar MFi preload order is also left for a human, not rewritten.
cat > "$CFG" <<EOF
{"carplay":{"envs":["IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production", "LD_PRELOAD=/mnt/app/eso/hmi/lib/libcarplay_mfi_file.so:/mnt/app/eso/hmi/lib/libcarplay_hook.so"]}}
EOF
cp "$CFG" "$TMP/wrong-order.json"
if sh "$TOOL" disable "$CFG" 2>/dev/null; then exit 1; fi
cmp "$CFG" "$TMP/wrong-order.json"
echo 'ok: unfamiliar preload order fails without changes'

echo 'all mfi_file_config tests passed'
