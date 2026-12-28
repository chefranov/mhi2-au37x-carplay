#!/bin/sh
# Add or remove the file-backed MFi identity on the CarPlay child's existing
# chefranov LD_PRELOAD entry.  The config is line-based on the head unit; do
# not add a second LD_PRELOAD entry or use sed/awk here.
#
# Usage: mfi_file_config.sh enable|disable [smartphone_integrator.json]
set -u

ACTION=${1:-}
CFG=${2:-/mnt/system/etc/eso/production/smartphone_integrator.json}
HOOK_PRELOAD=LD_PRELOAD=/mnt/app/eso/hmi/lib/libcarplay_hook.so
MFI_PRELOAD=LD_PRELOAD=/mnt/app/eso/hmi/lib/libcarplay_hook.so:/mnt/app/eso/hmi/lib/libcarplay_mfi_file.so
MFI_CERT=CP_MFI_CERT_FILE=/mnt/app/root/hooks/mfi/certificate.p7b
MFI_KEY=CP_MFI_KEY_FILE=/mnt/app/root/hooks/mfi/identity.pk8
MFI_WITH_ENV="$MFI_PRELOAD\", \"$MFI_CERT\", \"$MFI_KEY"
MFI_ENV_PAIR=", \"$MFI_CERT\", \"$MFI_KEY\""

case "$ACTION" in
    enable|disable) ;;
    *) echo "usage: $0 enable|disable [config]" >&2; exit 2 ;;
esac
[ -f "$CFG" ] || exit 0

# The common cases do not even replace the file, which makes upgrades and the
# hardware-chip path idempotent.
if [ "$ACTION" = enable ] && \
   grep -q "$MFI_PRELOAD" "$CFG" 2>/dev/null && \
   grep -q "$MFI_CERT" "$CFG" 2>/dev/null && \
   grep -q "$MFI_KEY" "$CFG" 2>/dev/null; then
    exit 0
fi
if [ "$ACTION" = disable ] && \
   ! grep -q 'libcarplay_mfi_file.so' "$CFG" 2>/dev/null && \
   ! grep -q 'CP_MFI_CERT_FILE' "$CFG" 2>/dev/null && \
   ! grep -q 'CP_MFI_KEY_FILE' "$CFG" 2>/dev/null; then
    exit 0
fi

TMP=$CFG.mfi-file.$$
trap 'rm -f "$TMP"' 0 1 2 15
cp -p "$CFG" "$TMP" || exit 1
: > "$TMP" || exit 1
ENABLED=0
CONFLICT=0
while IFS= read -r line || [ -n "$line" ]; do
    # First canonicalise our previous output (and the two standalone probes
    # used before this integration) back to chefranov's original preload.
    case "$line" in
        *libcarplay_mfi_file.so*)
            case "$line" in
                *"$MFI_PRELOAD"*)
                    head=${line%%"$MFI_PRELOAD"*}
                    tail=${line#*"$MFI_PRELOAD"}
                    line=$head$HOOK_PRELOAD$tail
                    ;;
                *)
                    # An unfamiliar preload order is left untouched rather
                    # than guessing at another mod's LD_PRELOAD value.
                    CONFLICT=1
                    ;;
            esac
            ;;
    esac
    case "$line" in
        *"$MFI_ENV_PAIR"*)
            head=${line%%"$MFI_ENV_PAIR"*}
            tail=${line#*"$MFI_ENV_PAIR"}
            line=$head$tail
            ;;
    esac

    # Then append MFi after chefranov, never before it, and add both identity
    # variables to the same env array.  chefranov's entry is unique to the
    # CarPlay child, including when a pretty-printed array spans lines.
    if [ "$ACTION" = enable ]; then
        case "$line" in
            *"$HOOK_PRELOAD"*)
                head=${line%%"$HOOK_PRELOAD"*}
                tail=${line#*"$HOOK_PRELOAD"}
                line=$head$MFI_WITH_ENV$tail
                ENABLED=$((ENABLED + 1))
                ;;
        esac
    fi
    echo "$line" >> "$TMP"
done < "$CFG"

if [ "$CONFLICT" != 0 ]; then
    echo "mfi_file_config: unfamiliar libcarplay_mfi_file.so preload in $CFG" >&2
    exit 1
fi
if [ "$ACTION" = enable ]; then
    if [ "$ENABLED" != 1 ] || \
       ! grep -q "$MFI_PRELOAD" "$TMP" 2>/dev/null || \
       ! grep -q "$MFI_CERT" "$TMP" 2>/dev/null || \
       ! grep -q "$MFI_KEY" "$TMP" 2>/dev/null; then
        echo "mfi_file_config: expected one chefranov preload in $CFG" >&2
        exit 1
    fi
elif grep -q 'libcarplay_mfi_file.so' "$TMP" 2>/dev/null || \
     grep -q 'CP_MFI_CERT_FILE' "$TMP" 2>/dev/null || \
     grep -q 'CP_MFI_KEY_FILE' "$TMP" 2>/dev/null; then
    echo "mfi_file_config: could not remove every file-MFi setting from $CFG" >&2
    exit 1
fi

mv "$TMP" "$CFG" || exit 1
trap - 0 1 2 15
exit 0
