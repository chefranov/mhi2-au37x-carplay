#!/bin/sh
#
# install.sh - installs the MHI2 AU37x CarPlay patches ON THE UNIT.
#
# Runs on the head unit itself (QNX 6.5 /bin/sh) - either over ssh/telnet
# after copying this directory across, or from the SD card via M.I.B.
# (Advanced Settings -> Run Custom Script; see custom.sh).
#
# What it does:
#   0. Checks the firmware train and stops, changing nothing, on anything
#      that is not MHI2_*_AU37x_* or MHI2_*_AU276_* (Audi Q2), on AU37x
#      ER builds up to P3242 (too old), or when another CarPlay/HMI mod is
#      on the unit (MIBSI, mib2q-carplay-rgi, unknown jars;
#      IGNORE_CONFLICTS=1 lets unknown jars through).
#      M.I.B.'s NavActiveIgnore jar is switched off, uninstall puts it back.
#   1. Remounts /mnt/app and /mnt/system read-write.
#   2. Backs up every file it is going to change, once, as <file>.orig.
#   3. Copies the jars into the HMI's jar directory (D-pad, cover art, and, on
#      firmware it was checked against, the parking-sensor popup beside CarPlay)
#      and the native hooks into /mnt/app/eso/hmi/lib.
#   4. Adds LD_PRELOAD for the cover-art hook to the carplay child in
#      smartphone_integrator.json - line-based, no sed (the unit has none).
#   5. Installs route guidance (RGI): the RGI jar, the cluster renderer with its
#      compiled shaders, and a shim in front of mm-ipod that preloads the hook
#      and starts the renderer's supervisor.  Skip it with RGI=0.
#   6. Installs the CarPlay map in the cluster (AltScreen): its renderer, the
#      renderer's compiled shaders and supervisor, and the marker that turns
#      it on.  Needs route guidance.
#   7. Removes the pre-drawn maneuver frames, if an older install left them
#      (with or without route guidance).
#   8. Undoes a part left out this time (RGI=0) that an earlier install put
#      there, and drops files earlier releases used and this one does not.
#   9. Tells you to reboot.
#
# What used to be installer options is chosen on the unit now, in the MMI
# under Connection manager -> Options -> CarPlay settings, and an install
# leaves those choices as they are.  What could keep the HMI from starting or
# upset a wireless adapter (the parking popup, the cluster map offered to
# adapters, the touchpad cursor) is installed switched off.  Left as options:
# IGNORE_CONFLICTS=1, RGI=0 (both for a unit with another mod on it) and
# WIRELESS_CARPLAY, which patches system files and so is never done unasked.
#
# Everything is idempotent: running it twice changes nothing the second time.
# POSIX sh only - no bashisms, and none of sed, awk or dirname: the unit
# has no such utilities.

set -u

JARS_DIR=/mnt/app/eso/hmi/lsd/jars
LIB_DIR=/mnt/app/eso/hmi/lib
SO_DEST=$LIB_DIR/libcarplay_hook.so
CFG=/mnt/system/etc/eso/production/smartphone_integrator.json
LOG=/tmp/carplay_install.log

# Route guidance (RGI).  RGI=0 leaves the whole feature out of the install;
# everything else here is unaffected either way.
RGI=${RGI:-1}
RGD_SO=$LIB_DIR/librgd_hook.so
RGD_JAR=$JARS_DIR/rgd_hook.jar
RENDER=$LIB_DIR/maneuver_render
ATLAS=$LIB_DIR/flag_atlas.rgba
BLANK=$LIB_DIR/rgd_blank.png
SHADER_DIR=$LIB_DIR/shaders
SUPERVISOR=$LIB_DIR/rgd_render_sup.sh
SBIN=/mnt/app/armle/usr/sbin
# Releases up to 2026-09-19 shipped ~5400 pre-drawn PNGs here, about 90 MB of
# them. The renderer replaced the lot, so an upgrade deletes them.
FRAMES_DIR=$LIB_DIR/rgd_frames
SHADERS="main.vert main.frag fxaa.vert fxaa.frag"

# The CarPlay map in the cluster.  Rides on route guidance (the jar declares its
# cluster context, the route-guidance supervisor starts its renderer), so
# RGI=0 leaves it out too.  Switched off and on in the CarPlay settings.
ALTSCREEN=1
[ "$RGI" = "0" ] && ALTSCREEN=0
ALT_RENDER=$LIB_DIR/altscreen_render
ALT_SUP=$LIB_DIR/altscreen_sup.sh
ALT_SHADER_DIR=$LIB_DIR/altscreen_shaders
ALT_SHADERS="main.vert video.frag intro.frag"
ALT_ON=/mnt/app/altscreen_inject
# Offering the cluster screen to a wireless adapter that does not ask for it
# (the Carlinkit 2Air, #25) is a row of the CarPlay settings, off unless
# ticked there: an adapter that cannot handle a second screen may take it for
# its main one.
ALT_FORCE=/mnt/app/altscreen_force

# The parking-sensor popup beside CarPlay replaces seven stock HMI classes, and
# other firmware carries other versions of them: on CN P0916 the HMI never came
# up (#27) with P5089's.  So each build gets one made from its own classes
# (pdc_hook_<variant>.jar), only builds whose classes were checked get one at
# all, and it is installed switched off: the jar goes to eso/hmi/lib, where
# the HMI loads nothing, and the CarPlay settings copy it into the jar
# directory when ticked.  A copy already there (switched on, or from an
# earlier PDC=1 install) is refreshed and stays on.
PDC_STASH=$LIB_DIR/pdc_hook.jar
PDC_LIVE=$JARS_DIR/pdc_hook.jar

# No `dirname` either - see the note in custom.sh.  ${0%/*} strips the last
# /component, but leaves $0 untouched when it has no slash at all, so the
# no-slash case has to pick "." explicitly.
if [ -z "${SRC_DIR:-}" ]; then
    case $0 in
        */*) SRC_DIR=${0%/*} ;;
        *)   SRC_DIR=. ;;
    esac
fi
BIN_DIR=$SRC_DIR/bin

say() {
    echo "$@"
    echo "$@" >> "$LOG" 2>/dev/null
}

die() {
    say "!! $*"
    say "!! ABORTED - nothing further was changed."
    exit 1
}

: > "$LOG" 2>/dev/null
say "=== MHI2 AU37x CarPlay patches - install ==="
if [ -f "$SRC_DIR/VERSION" ]; then
    read -r VERSION < "$SRC_DIR/VERSION"
    say "release: $VERSION"
fi

# ---------------------------------------------------------------- unit check
[ -d /mnt/app/eso ] || die "/mnt/app/eso not found - this is not an MHI2 unit"
[ -f "$CFG" ] || die "$CFG not found - unexpected firmware layout, stopping"

# The firmware train.  The jars replace stock HMI classes outright, and other
# trains carry other versions of them: on MHI2_US_AUG22 neither the D-pad nor
# route guidance even compiles, and on the unit that is a black main screen.
# So anything that is not MHI2_*_AU37x_* stops here, before a single write.
# MHI2_*_AU276_* (Audi Q2) is let through: its HMI classes are identical, and
# the release is confirmed working on a Q2.
#
# Two sources, the way M.I.B. reads them.  First the text file the software
# update leaves on rcc's persist partition; then the EEPROM, 19 bytes at 0x3A0,
# through modifyE2P on rcc.  The unit has no xxd, sed, tr or printf, so the
# EEPROM bytes are compared as hex: "MHI2_" at 0..4, "_AU37x_" or "_AU276_"
# at 7..13, the build ("P3242") at 14..18.  A trailing CR in the text file
# is harmless: the pattern ends in *.
#
# European AU37x builds up to P3242 are older than the HMI classes replaced
# here and are refused (TRAIN_OK=2).  P3242: compared against its lsd.jxe
# (#70), the D-pad and route guidance do not compile - its ClusterService and
# CarPlay input controller predate classes and constants they call.  P3620
# works (#64); what lies between is unknown and let through.  Build numbers
# are per region (CN P0817 and P1003 work), so only ER builds are compared.
ER_OLDEST_OK=3243

# er_build_too_old NNNN - true when the four digits are an ER build that
# predates ER_OLDEST_OK.  Anything that is not four digits is not judged.
er_build_too_old() {
    case "$1" in
        [0-9][0-9][0-9][0-9]) [ "$1" -lt "$ER_OLDEST_OK" ] ;;
        *) return 1 ;;
    esac
}

# The ER build number from the EEPROM bytes: region "ER" at 5..6 (45 52),
# "P" at 14 (50), four ASCII digits at 15..18 (3x).  Prints nothing otherwise.
er_build_from_hex() {
    set -- $1
    [ $# -ge 19 ] || return 0
    case "$6 $7 ${15}" in "45 52 50") ;; *) return 0 ;; esac
    _n=""
    for _b in "${16}" "${17}" "${18}" "${19}"; do
        case "$_b" in 3[0-9]) _n="$_n${_b#3}" ;; *) return 0 ;; esac
    done
    echo "$_n"
}
TRAIN=""
for f in /net/rcc/mnt/efs-persist/SWDL/CachedTrain.txt /mnt/efs-persist/SWDL/CachedTrain.txt; do
    if [ -f "$f" ]; then
        read -r TRAIN < "$f"
        break
    fi
done

TRAIN_OK=""
case "$TRAIN" in
    MHI2_ER_AU37[xX]_P[0-9][0-9][0-9][0-9]*)
        ER_BUILD=${TRAIN#MHI2_ER_AU37?_P}; ER_BUILD=${ER_BUILD%"${ER_BUILD#????}"}
        if er_build_too_old "$ER_BUILD"; then TRAIN_OK=2; else TRAIN_OK=1; fi ;;
    MHI2_*_AU37[xX]_*|MHI2_*_AU276_*) TRAIN_OK=1 ;;
    "") ;;
    *) TRAIN_OK=0 ;;
esac

if [ -z "$TRAIN_OK" ]; then
    HEX=""
    for tok in $(on -f rcc /net/rcc/usr/apps/modifyE2P r 3A0 19 2>/dev/null); do
        case "$tok" in
            [0-9a-fA-F][0-9a-fA-F]) HEX="$HEX $tok" ;;
        esac
    done
    case "$HEX" in
        " 4"[dD]" 48 49 32 5"[fF]" "??" "??" 5"[fF]" 41 55 33 37 "[57]"8 5"[fF]*)
            ER_BUILD=$(er_build_from_hex "$HEX")
            if er_build_too_old "$ER_BUILD"; then
                TRAIN_OK=2; TRAIN="MHI2_ER_AU37x_P$ER_BUILD (from EEPROM)"
            else
                TRAIN_OK=1; TRAIN="MHI2_??_AU37x_* (from EEPROM)"
            fi ;;
        " 4"[dD]" 48 49 32 5"[fF]" "??" "??" 5"[fF]" 41 55 32 37 36 5"[fF]*)
            TRAIN_OK=1; TRAIN="MHI2_??_AU276_* (from EEPROM)" ;;
        "") ;;
        *) TRAIN_OK=0; TRAIN="(EEPROM bytes:$HEX)" ;;
    esac
fi

case "$TRAIN_OK" in
    1) say "firmware train: $TRAIN - ok" ;;
    0) say "!! firmware train: $TRAIN"
       say "!! These patches are for MHI2_*_AU37x_* and MHI2_*_AU276_* firmware only."
       say "!! They replace stock HMI classes of that firmware, and on another train"
       say "!! they can leave the main screen black. See"
       say "!! https://github.com/chefranov/mhi2-au37x-carplay/wiki/Compatibility"
       die "unsupported firmware train" ;;
    2) say "!! firmware train: $TRAIN"
       say "!! This AU37x build is older than the HMI classes these patches replace:"
       say "!! the D-pad and route guidance do not match it, and installing would most"
       say "!! likely keep the MMI from starting. Update the firmware first (P5089 is"
       say "!! the tested build). See"
       say "!! https://github.com/chefranov/mhi2-au37x-carplay/wiki/Compatibility"
       die "firmware build too old" ;;
    *) say "!! could not read the firmware train (no CachedTrain.txt, no EEPROM answer)."
       say "!! Installing without knowing it is how a black main screen happens."
       say "!! Please open an issue and attach this log."
       die "firmware train unknown" ;;
esac

# fsize FILE - the size in bytes, or nothing.  No stat or wc on the unit.
fsize() {
    set -- $(ls -l "$1" 2>/dev/null)
    echo "${5:-}"
}

# The build the per-build parts below are chosen by.  P5153 and P5169 are
# later SWDL labels of P5089's software: a P5153 backup matched ours file for
# file (lsd.jxe, ifs-root, every entry of app.img).  They count as P5089 only
# when the unit's HMI image is P5089's size; otherwise the parts made for one
# build (PDC, cursor, two fingers, wireless) are left out as on any other.
FW="$TRAIN"
case "$TRAIN" in
    MHI2_ER_AU37[xX]_P5153*|MHI2_ER_AU37[xX]_P5169*)
        if [ "$(fsize /ifs/lsd.jxe)" = 60645336 ]; then
            FW=MHI2_ER_AU37x_P5089
            say "HMI: the same as P5089 - P5089's build of every part"
        else
            say "HMI: /ifs/lsd.jxe is not P5089's (size $(fsize /ifs/lsd.jxe)) - parts made for P5089 only are left out"
        fi ;;
    # Two builds are called P4203: MU 1168, known here by that name, and MU 0918,
    # which is CN P1003's software - its btstack, smartphone_integrator and
    # dio_manager but for the build stamps, its CarPlay classes (#143).
    MHI2_ER_AU37[xX]_P4203*)
        if [ "$(fsize /ifs/lsd.jxe)" = 60284926 ]; then
            FW=MHI2_CN_AU37x_P1003
            say "HMI: MU 0918's P4203, the same as CN P1003 - P1003's build of every part"
        fi ;;
    # The same on the Q2: P5154 carries P5088's software file for file.
    MHI2_ER_AU276_P5154*)
        if [ "$(fsize /ifs/lsd.jxe)" = 60618295 ]; then
            FW=MHI2_ER_AU276_P5088
            say "HMI: the same as P5088 - P5088's build of every part"
        else
            say "HMI: /ifs/lsd.jxe is not P5088's (size $(fsize /ifs/lsd.jxe)) - parts made for P5088 only are left out"
        fi ;;
esac

# ---------------------------------------------------------------- payload
say "payload: $BIN_DIR"
for f in coverart_hook.jar dpad_hook.jar libcarplay_hook.so; do
    [ -f "$BIN_DIR/$f" ] || die "missing payload file: $BIN_DIR/$f"
done

if [ "$RGI" != "0" ]; then
    for f in rgd_hook.jar librgd_hook.so; do
        [ -f "$BIN_DIR/$f" ] || die "missing payload file: $BIN_DIR/$f (or set RGI=0)"
    done
    for f in maneuver_render flag_atlas.rgba rgd_blank.png; do
        [ -f "$BIN_DIR/$f" ] || die "missing payload file: $BIN_DIR/$f (or set RGI=0)"
    done
    for s in $SHADERS; do
        [ -f "$BIN_DIR/shaders/$s.bin" ] || \
            die "missing compiled shader: $BIN_DIR/shaders/$s.bin (or set RGI=0)"
    done
    say "route guidance: ON (RGI=0 skips it)"
    if [ "$ALTSCREEN" != "0" ]; then
        for f in altscreen_render altscreen_sup.sh; do
            [ -f "$BIN_DIR/$f" ] || die "missing payload file: $BIN_DIR/$f"
        done
        for s in $ALT_SHADERS; do
            [ -f "$BIN_DIR/altscreen_shaders/$s.bin" ] || \
                die "missing compiled shader: $BIN_DIR/altscreen_shaders/$s.bin"
        done
        say "CarPlay map in the cluster: ON (the CarPlay settings switch it off)"
    else
        say "CarPlay map in the cluster: SKIPPED"
    fi
else
    say "route guidance: SKIPPED (RGI=0)"
fi

PDC=1
PDC_JAR=pdc_hook.jar
case "$FW" in
    MHI2_ER_AU37[xX]_P5089*|MHI2_ER_AU276_P5088*|MHI2_US_AU37[xX]_P5107*) ;;
    MHI2_ER_AU276_P5510*|MHI2_ER_AU276_P5515*|MHI2_ER_AU276_P5600*|MHI2_US_AU37[xX]_K5512*) PDC_JAR=pdc_hook_p5600.jar ;;
    MHI2_CN_AU37[xX]_P0916*|MHI2_CN_AU37[xX]_P1003*) PDC_JAR=pdc_hook_cn-p0916.jar ;;
    MHI2_CN_AU37[xX]_P0817*|MHI2_TW_AU276_P0901*) PDC_JAR=pdc_hook_cn-p0817.jar ;;
    MHI2_CN_AU276_P1215*) PDC_JAR=pdc_hook_q2-cn-p1215.jar ;;
    MHI2_CN_AU276_P1603*) PDC_JAR=pdc_hook_q2-cn-p1603.jar ;;
    MHI2_ER_AU37[xX]_P4203*|MHI2_ER_AU276_P4206*|MHI2_US_AU37[xX]_P4163*|MHI2_US_AU37[xX]_P4219*|MHI2_CN_AU37[xX]_P0727*|MHI2_ER_AU37[xX]_P3620*) PDC_JAR=pdc_hook_a3-p4203.jar ;;
    *) PDC=0
       say "parking popup beside CarPlay: not checked on this firmware - left out" ;;
esac
# the switch is in the CarPlay settings, which come with route guidance
[ "$RGI" = "0" ] && [ ! -f "$PDC_LIVE" ] && PDC=0
if [ "$PDC" = "1" ] && [ ! -f "$BIN_DIR/$PDC_JAR" ]; then
    die "missing payload file: $BIN_DIR/$PDC_JAR"
fi

# The touchpad cursor on the CarPlay screen. Installed switched off; the
# CarPlay settings screen turns it on. Its overlay of the phone-service proxy
# has to match the stock class: CN builds name the superclass differently and
# get a jar of their own (so do A3 P4203, Q2 P4206 and US P4163/P4219, which have the CN classes). Only
# builds whose classes were compared are listed.
CURSOR=0
CURSOR_JAR=cursor_hook.jar
case "$FW" in
    MHI2_ER_AU37[xX]_P5089*|MHI2_ER_AU276_P5088*|MHI2_ER_AU276_P5510*|MHI2_ER_AU276_P5515*|\
    MHI2_ER_AU276_P5600*|\
    MHI2_US_AU37[xX]_K5512*|MHI2_US_AU37[xX]_P5107*) CURSOR=1 ;;
    MHI2_CN_AU37[xX]_P0817*|MHI2_CN_AU37[xX]_P0916*|MHI2_CN_AU37[xX]_P1003*|MHI2_ER_AU37[xX]_P4203*|\
    MHI2_ER_AU276_P4206*|MHI2_US_AU37[xX]_P4163*|MHI2_US_AU37[xX]_P4219*|\
    MHI2_CN_AU276_P1215*|MHI2_CN_AU276_P1603*|MHI2_TW_AU276_P0901*)
        CURSOR=1; CURSOR_JAR=cursor_hook_cn.jar ;;
    MHI2_CN_AU37[xX]_P0727*|MHI2_ER_AU37[xX]_P3620*) CURSOR=1; CURSOR_JAR=cursor_hook_cn0727.jar ;;
    *) say "touchpad cursor: not checked on this firmware - left out" ;;
esac
if [ "$CURSOR" = "1" ]; then
    for f in cursor_render cursor_sup.sh $CURSOR_JAR; do
        [ -f "$BIN_DIR/$f" ] || die "missing payload file: $BIN_DIR/$f"
    done
fi

# Two-finger drag and pinch on the touchpad: a patch of the stock touchpad
# widget (VirtualButton), the same class on P5089, US K5512/P5107 and Q2 P5088/P5510/P5515/P5600; CN
# builds have another and get a jar of their own.
TOUCHPAD=0
TOUCHPAD_JAR=touchpad_widget.jar
case "$FW" in
    MHI2_ER_AU37[xX]_P5089*|MHI2_ER_AU276_P5088*|MHI2_ER_AU276_P5510*|MHI2_ER_AU276_P5515*|\
    MHI2_ER_AU276_P5600*|\
    MHI2_US_AU37[xX]_K5512*|MHI2_US_AU37[xX]_P5107*) TOUCHPAD=1 ;;
    MHI2_CN_AU37[xX]_P0817*|MHI2_CN_AU37[xX]_P0916*|MHI2_CN_AU37[xX]_P1003*|MHI2_ER_AU37[xX]_P4203*|\
    MHI2_ER_AU276_P4206*|MHI2_US_AU37[xX]_P4163*|MHI2_US_AU37[xX]_P4219*|\
    MHI2_CN_AU37[xX]_P0727*|MHI2_ER_AU37[xX]_P3620*|MHI2_CN_AU276_P1215*|MHI2_CN_AU276_P1603*|MHI2_TW_AU276_P0901*)
        TOUCHPAD=1; TOUCHPAD_JAR=touchpad_widget_cn.jar ;;
esac
[ -f "$BIN_DIR/$TOUCHPAD_JAR" ] || TOUCHPAD=0


# ---------------------------------------------------------------- wireless CarPlay
# The phone connects over the unit's own Wi-Fi hotspot.  It replaces two stock
# programs, btstack and smartphone_integrator, with patched copies; the release
# carries only the patched byte ranges, applied here to the unit's own stock
# files, and only to files of exactly the stock size of the one build they were
# made from (P5089).  It also adds rules for the hotspot to the four firewall
# profiles and one line to boot.sh, both on /mnt/system, each with a
# .carplay-stock copy that uninstall puts back.
#   WIRELESS_CARPLAY=1   install it          (an empty WIRELESS_CARPLAY file)
#   WIRELESS_CARPLAY=0   remove it           (an empty NO_WIRELESS_CARPLAY file)
#   unset                refresh it if it is there, otherwise leave it out
WIRELESS_CARPLAY=${WIRELESS_CARPLAY:-}
APPS=/mnt/app/eso/bin/apps
WL_BT=$APPS/btstack
WL_SI=$APPS/smartphone_integrator
WL_H=/mnt/app/root/hooks
WL_SIW=/mnt/app/root/si-wireless
WL_PAY=$BIN_DIR/wireless
WL_PF="pf.conf pf.ecm0.conf pf.mlan0.conf pf.ppp0.conf"
WL_BT_STOCK=1846756
WL_BT_PATCH=btstack
WL_RESUME_JAR=wireless_resume.jar
# smartphone_integrator differs per build: the stock size and the patch made
# for it (patch/<dir>).  btstack is the same on both (six bytes of build stamp
# apart, outside the patched ranges).
WL_SI_STOCK=811600
WL_SI_PATCH=smartphone_integrator
case "$FW" in
    MHI2_ER_AU276_P5088*) WL_SI_STOCK=811560; WL_SI_PATCH=smartphone_integrator.811560 ;;
    # CN P0916 and P1003 carry the same programs; their btstack differs too,
    # and the resume hook is built from their own TerminalMode classes.
    MHI2_CN_AU37[xX]_P0916*|MHI2_CN_AU37[xX]_P1003*)
        WL_BT_STOCK=1846432; WL_BT_PATCH=btstack.1846432
        WL_SI_STOCK=806703; WL_SI_PATCH=smartphone_integrator.806703
        WL_RESUME_JAR=wireless_resume_cn.jar ;;
    MHI2_CN_AU37[xX]_P0817*)
        WL_BT_STOCK=1846440; WL_BT_PATCH=btstack.1846440
        WL_SI_STOCK=806523; WL_SI_PATCH=smartphone_integrator.806523
        WL_RESUME_JAR=wireless_resume_cn0817.jar ;;
    # CN P0727: an older source, everything of its own.  Two builds carry this
    # name, one per skin (EvoHigh, EvoHighScale): their integrators differ in
    # size, btstack only in its build stamp.
    MHI2_CN_AU37[xX]_P0727*)
        WL_BT_STOCK=1865815; WL_BT_PATCH=btstack.1865815
        WL_SI_STOCK=793137; WL_SI_PATCH=smartphone_integrator.793137
        if [ "$(fsize "$WL_SI")" = "793145" ] || [ "$(fsize "$WL_SI.carplay-stock")" = "793145" ]; then
            WL_SI_STOCK=793145; WL_SI_PATCH=smartphone_integrator.793145
        fi
        WL_RESUME_JAR=wireless_resume_cn0727.jar ;;
    # A3 P3620: CN P0727's source and HMI classes; its integrator is as long as
    # P0727's but is another file, hence a patch of its own name.
    MHI2_ER_AU37[xX]_P3620*)
        WL_BT_STOCK=1865807; WL_BT_PATCH=btstack.1865807
        WL_SI_STOCK=793137; WL_SI_PATCH=smartphone_integrator.793137-p3620
        WL_RESUME_JAR=wireless_resume_cn0727.jar ;;
    # Q2 of the Chinese HMI generation: CN P1215 has programs of its own, TW
    # P0901 shares btstack's patch and the resume hook with CN P0817.
    MHI2_CN_AU276_P1215*)
        WL_BT_STOCK=1846426; WL_BT_PATCH=btstack.1846426
        WL_SI_STOCK=807049; WL_SI_PATCH=smartphone_integrator.807049
        WL_RESUME_JAR=wireless_resume_q2p1215.jar ;;
    # CN Q2 P1603: P1215's HMI classes (its resume hook), btstack and the
    # integrator of its own.
    MHI2_CN_AU276_P1603*)
        WL_BT_STOCK=1849289; WL_BT_PATCH=btstack.1849289
        WL_SI_STOCK=806990; WL_SI_PATCH=smartphone_integrator.806990
        WL_RESUME_JAR=wireless_resume_q2p1215.jar ;;
    MHI2_TW_AU276_P0901*)
        WL_BT_STOCK=1846440; WL_BT_PATCH=btstack.1846440
        WL_SI_STOCK=806531; WL_SI_PATCH=smartphone_integrator.806531
        WL_RESUME_JAR=wireless_resume_cn0817.jar ;;
    # A3 P4203: the Chinese HMI generation on an ER train, its classes CN P0817's.
    MHI2_ER_AU37[xX]_P4203*)
        WL_BT_STOCK=1846436; WL_BT_PATCH=btstack.1846436
        WL_SI_STOCK=806516; WL_SI_PATCH=smartphone_integrator.806516
        WL_RESUME_JAR=wireless_resume_cn0817.jar ;;
    # Q2 P4206: P4203's classes, libairplay and btstack (its build stamp apart),
    # an integrator of its own.
    MHI2_ER_AU276_P4206*)
        WL_BT_STOCK=1846436; WL_BT_PATCH=btstack.1846436
        WL_SI_STOCK=806524; WL_SI_PATCH=smartphone_integrator.806524
        WL_RESUME_JAR=wireless_resume_cn0817.jar ;;
    # US P4163: P4203's classes and libairplay, btstack and the integrator of
    # its own (one byte shorter each).
    MHI2_US_AU37[xX]_P4163*)
        WL_BT_STOCK=1846435; WL_BT_PATCH=btstack.1846435
        WL_SI_STOCK=806515; WL_SI_PATCH=smartphone_integrator.806515
        WL_RESUME_JAR=wireless_resume_cn0817.jar ;;
    # US P4219: the same classes and libairplay; btstack has P4203's size but
    # is another file, hence a patch of its own name.
    MHI2_US_AU37[xX]_P4219*)
        WL_BT_STOCK=1846436; WL_BT_PATCH=btstack.1846436-us4219
        WL_SI_STOCK=806540; WL_SI_PATCH=smartphone_integrator.806540-us4219
        WL_RESUME_JAR=wireless_resume_cn0817.jar ;;
    # Q2 P5600: P5089's HMI classes (the resume hook is P5089's), its own
    # btstack and smartphone_integrator.
    MHI2_ER_AU276_P5600*)
        WL_BT_STOCK=1854449; WL_BT_PATCH=btstack.1854449
        WL_SI_STOCK=813027; WL_SI_PATCH=smartphone_integrator.813027 ;;
    # US K5512: P5089's HMI classes too, btstack and smartphone_integrator of
    # its own.  Q2 P5515 has the same two programs but for their build stamps.
    MHI2_US_AU37[xX]_K5512*|MHI2_ER_AU276_P5515*)
        WL_BT_STOCK=1849609; WL_BT_PATCH=btstack.1849609
        WL_SI_STOCK=811619; WL_SI_PATCH=smartphone_integrator.811619 ;;
    # Q2 P5510: P5515 with a shorter version string in btstack.
    MHI2_ER_AU276_P5510*)
        WL_BT_STOCK=1849601; WL_BT_PATCH=btstack.1849601
        WL_SI_STOCK=811619; WL_SI_PATCH=smartphone_integrator.811619 ;;
    # US P5107: the same, close to P5089.
    MHI2_US_AU37[xX]_P5107*)
        WL_BT_STOCK=1846757; WL_BT_PATCH=btstack.1846757
        WL_SI_STOCK=811749; WL_SI_PATCH=smartphone_integrator.811749 ;;
esac
# The markers alone say it is here.  WL_PART is one of them: it stands from
# before the first program is touched until the last part is in place, so an
# install cut short is taken for ours by the next run, which can finish it or
# (NO_WIRELESS_CARPLAY) take it back.
WL_PART=/mnt/app/carplay_wireless_part
WL_INSTALLED=0
if [ -f /mnt/app/carplay_wireless ] || [ -f /mnt/app/carplay_wireless_off ] || [ -f "$WL_PART" ]; then
    WL_INSTALLED=1
fi
WL=0
case "$WIRELESS_CARPLAY" in
    1) WL=1 ;;
    0) ;;
    *) WL=$WL_INSTALLED ;;
esac

# wl_why REASON - wireless cannot go on: say why and leave it out.  An install
# that is already there is not half-removed by a failed check: stop instead.
wl_why() {
    say "!! wireless CarPlay: $*"
    if [ "$WL_INSTALLED" = "1" ]; then
        die "wireless CarPlay is installed but cannot be refreshed - run with NO_WIRELESS_CARPLAY to remove it"
    fi
    say "!! wireless CarPlay left out; everything else installs as usual."
    WL=0
}

# wl_stock_ok FILE STOCK_SIZE - the stock file is here or kept aside.
wl_stock_ok() {
    [ "$(fsize "$1")" = "$2" ] || [ "$(fsize "$1.carplay-stock")" = "$2" ]
}

# wl_pf PROFILE - which known stock this firewall profile is: "SIZE DIR", DIR
# the payload folder of our profile made from it (. = M.I.B.'s, with its SSH
# rules; factory = the factory one; mib6031 = M.I.B.'s with port 6031 opened
# on carplay0 by another mod, #121).  Nothing when the stock is unknown.  A
# copy kept aside by an earlier install decides first.
wl_pf() {
    while read -r _p _sz _dir; do
        [ "$_p" = "$1" ] || continue
        [ "$(fsize "/mnt/system/etc/$1.carplay-stock")" = "$_sz" ] && { echo "$_sz $_dir"; return 0; }
    done < "$WL_PAY/pf/stock-sizes"
    while read -r _p _sz _dir; do
        [ "$_p" = "$1" ] || continue
        [ "$(fsize "/mnt/system/etc/$1")" = "$_sz" ] && { echo "$_sz $_dir"; return 0; }
    done < "$WL_PAY/pf/stock-sizes"
    return 1
}

if [ "$WL" = "1" ]; then
    case "$FW" in
        MHI2_ER_AU37[xX]_P5089*|MHI2_ER_AU37[xX]_P3620*|MHI2_ER_AU37[xX]_P4203*|MHI2_ER_AU276_P4206*|MHI2_ER_AU276_P5088*|MHI2_ER_AU276_P5510*|MHI2_ER_AU276_P5515*|MHI2_ER_AU276_P5600*|MHI2_US_AU37[xX]_K5512*|MHI2_US_AU37[xX]_P5107*|MHI2_US_AU37[xX]_P4163*|MHI2_US_AU37[xX]_P4219*) ;;
        MHI2_CN_AU37[xX]_P0727*|MHI2_CN_AU37[xX]_P0817*|MHI2_CN_AU37[xX]_P0916*|MHI2_CN_AU37[xX]_P1003*) ;;
        MHI2_CN_AU276_P1215*|MHI2_CN_AU276_P1603*|MHI2_TW_AU276_P0901*) ;;
        *) wl_why "made for A3 P3620/P4203/P5089/P5153/P5169, US K5512/P5107/P4163/P4219, CN P0727/P0817/P0916/P1003, Q2 P4206/P5088/P5154/P5510/P5515/P5600, CN P1215/P1603 and TW P0901 only, this unit runs $TRAIN" ;;
    esac
fi
if [ "$WL" = "1" ] && [ "$RGI" = "0" ]; then
    wl_why "needs route guidance (it carries the wireless session), and RGI=0 is set"
fi
if [ "$WL" = "1" ]; then
    for f in lib/libcarplay_hook.so lib/librgd_wireless.so si/libsi_adapter.so si/si_startup \
             si/wifi_visible hooks/rc_local_manage.sh hooks/wireless_si_runtime.sh \
             hooks/wireless-daemon hooks/wireless_runtime hooks/wireless_autoconf \
             patch/$WL_BT_PATCH/list patch/$WL_SI_PATCH/list pf/stock-sizes; do
        [ -f "$WL_PAY/$f" ] || { wl_why "missing payload file $WL_PAY/$f"; break; }
    done
    [ "$WL" = "1" ] && [ ! -f "$BIN_DIR/$WL_RESUME_JAR" ] && wl_why "missing payload file $BIN_DIR/$WL_RESUME_JAR"
fi
if [ "$WL" = "1" ]; then
    wl_stock_ok "$WL_BT" "$WL_BT_STOCK" || \
        wl_why "$WL_BT is not the stock file (size $(fsize "$WL_BT")) - another mod?"
fi
if [ "$WL" = "1" ]; then
    wl_stock_ok "$WL_SI" "$WL_SI_STOCK" || \
        wl_why "$WL_SI is not the stock file (size $(fsize "$WL_SI")) - another mod?"
fi
if [ "$WL" = "1" ]; then
    for p in $WL_PF; do
        wl_pf "$p" > /dev/null || \
            { wl_why "/mnt/system/etc/$p is not a stock firewall profile we know (size $(fsize "/mnt/system/etc/$p"))"; break; }
    done
fi
if [ "$WL" = "1" ]; then
    for f in /mnt/app/armle/usr/bin/awk /mnt/app/armle/usr/bin/sed /mnt/app/armle/usr/bin/dirname \
             /mnt/app/armle/sbin/uaputl /mnt/app/armle/usr/sbin/mdnsd; do
        [ -x "$f" ] || { wl_why "$f not found on the unit"; break; }
    done
fi
if [ "$WL" = "1" ]; then
    PATH=$PATH:/mnt/app/armle/usr/bin sh "$WL_PAY/hooks/rc_local_manage.sh" preflight \
        /mnt/app/root/rc.local /mnt/system/etc/boot/boot.sh >> "$LOG" 2>&1 || \
        wl_why "/mnt/system/etc/boot/boot.sh has no place for the start line"
fi
if [ "$WL" = "1" ]; then
    say "wireless CarPlay: ON (NO_WIRELESS_CARPLAY removes it)"
    # The switch in the CarPlay settings outlives a reinstall (issue #104).
    [ -f /mnt/app/carplay_wireless_off ] && \
        say "note: wireless CarPlay is switched off in Connection manager -> Options -> CarPlay settings; switch it on there"
elif [ "$WIRELESS_CARPLAY" = "0" ] && [ "$WL_INSTALLED" = "1" ]; then
    say "wireless CarPlay: will be removed"
else
    say "wireless CarPlay: off (WIRELESS_CARPLAY installs it on A3 P3620/P4203/P5089/P5153/P5169, US K5512/P5107/P4163/P4219, CN P0727/P0817/P0916/P1003, Q2 P4206/P5088/P5154/P5510/P5515/P5600/CN P1215/CN P1603/TW P0901)"
fi

if [ ! -f /mnt/app/armle/usr/lib/libiap2client.so.1 ]; then
    say "!! WARNING: libiap2client.so.1 not found."
    say "!! Cover art needs the HARMAN iAP2 stack. The DPAD patch is unaffected."
fi

# ---------------------------------------------------------------- other mods
# Other CarPlay and cluster mods replace the same stock HMI classes, or the same
# processes (dio_manager, mm-ipod, the iAP2 driver).  Two of them on one unit is
# how the main screen goes black: whichever jar the HMI loads first wins, and a
# mix of two versions of one class can keep the HMI from starting at all.  So
# look before writing anything, and stop on what is known to clash.
#
# Jars nobody here recognises stop the install too, because a black screen is
# the price of guessing wrong.  IGNORE_CONFLICTS=1 (an empty IGNORE_CONFLICTS
# file on the card) lets them through; it does not override the known clashes.
IGNORE_CONFLICTS=${IGNORE_CONFLICTS:-0}
LSD_SH=/mnt/app/eso/hmi/lsd/lsd.sh
[ -f "$LSD_SH" ] || LSD_SH=/eso/hmi/lsd/lsd.sh
CONFLICT=0
NAVIGNORE=""
UNKNOWN=""

say ""
say "--- other mods ---"

# MIBSI: replaces dio_manager, gal, the iAP2 driver and lsd.sh, and keeps its
# files under directories named after itself.
for d in /mnt/app/root/mibsi-* /eso/lib/mibsi-* /mnt/app/eso/lib/mibsi-* /eso/mibsi-*; do
    if [ -e "$d" ]; then
        say "!! MIBSI is installed ($d)."
        say "!!   Remove it with its own uninstall card first, then run this again."
        CONFLICT=1
        break
    fi
done

# Anything put on the HMI classpath ahead of the stock jars.  Stock lsd.sh only
# ever appends to BOOTCLASSPATH; a line that prepends is somebody's mod.
if [ -f "$LSD_SH" ] && grep -q -e 'BOOTCLASSPATH="/' -e '/mnt/app/root/' "$LSD_SH"; then
    say "!! $LSD_SH has been changed: it puts other code on the HMI classpath."
    say "!!   Uninstall whatever changed it first (MIBSI does this)."
    CONFLICT=1
fi

# mib2q-carplay-rgi and its forks: their own startup hooks and a patched
# smartphone_integrator.
# Our own wireless CarPlay keeps the same .carplay-stock copy; its markers
# tell it apart.
if [ -f /mnt/app/root/hooks/carplay_startup.sh ] || \
   { [ -f /mnt/app/eso/bin/apps/smartphone_integrator.carplay-stock ] && [ "$WL_INSTALLED" = "0" ]; }; then
    say "!! Another CarPlay mod is installed (mib2q-carplay-rgi or a fork, /mnt/app/root/hooks/)."
    say "!!   Uninstall it first."
    CONFLICT=1
fi

# A wrapper in front of mm-ipod that is not ours.  Ours keeps the real binary
# in rgd_real/; without that directory mm-ipod must still be the stock binary.
# grep finds nothing in a binary on this unit, which is exactly the test.
if [ "$RGI" != "0" ] && [ ! -f "$SBIN/rgd_real/mm-ipod" ] && \
   grep -q '^#!' "$SBIN/mm-ipod" 2>/dev/null; then
    say "!! $SBIN/mm-ipod is a script, not the stock binary - another mod wraps it."
    say "!!   Uninstall that mod first, or install with RGI=0 (NO_RGI on the card)."
    CONFLICT=1
fi

# Somebody else's LD_PRELOAD on the carplay child, i.e. inside dio_manager.  The
# config step below refuses this too, but by then the jars are already copied;
# asking here leaves the unit untouched.
if ! grep "libcarplay_hook.so" "$CFG" > /dev/null 2>&1; then
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            *IPL_CONFIG_DIR_DIO_MANAGER*LD_PRELOAD*|*LD_PRELOAD*IPL_CONFIG_DIR_DIO_MANAGER*)
                say "!! dio_manager already has an LD_PRELOAD of its own in $CFG:"
                say "!!   $line"
                say "!!   Another mod hooks into CarPlay. Uninstall it first."
                CONFLICT=1
                ;;
        esac
    done < "$CFG"
fi

# The two things the later steps would stop on, asked now, while stopping
# still leaves the unit untouched: the config must have exactly one carplay env
# line to add the hook to, and mm-ipod must be where the shim goes.
if ! grep "libcarplay_hook.so" "$CFG" > /dev/null 2>&1; then
    HITS=0
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in *IPL_CONFIG_DIR_DIO_MANAGER*) HITS=$((HITS + 1)) ;; esac
    done < "$CFG"
    if [ "$HITS" != "1" ]; then
        say "!! $CFG: expected exactly 1 carplay env line, found $HITS."
        say "!!   Unexpected firmware layout - please open an issue and attach this log."
        CONFLICT=1
    fi
fi
if [ "$RGI" != "0" ] && [ ! -f "$SBIN/mm-ipod" ]; then
    say "!! $SBIN/mm-ipod not found - unexpected firmware layout."
    say "!!   Route guidance cannot be installed here; RGI=0 (NO_RGI on the card) leaves it out."
    CONFLICT=1
fi

# The jars the HMI loads.  lsd.sh puts every *.jar and *.zip in this directory
# on the classpath, so the names say what is there.
for j in "$JARS_DIR"/*.jar "$JARS_DIR"/*.zip; do
    [ -f "$j" ] || continue
    n=${j##*/}
    case "$n" in
        AppDevelopment.jar|DevelopmentStubEvo.jar|RemoteHMI-Libs-Ext.jar|diag.jar|\
        lang_data.zip|locale.zip|xEventRecorder.jar|xEventRecorderEvo.jar|\
        xTcpKeyPanel.jar|xTcpLog.jar|de.awtce.jpstr.jar)
            ;;  # stock; the last one is in Japanese firmware (#126)
        dpad_hook.jar|coverart_hook.jar|rgd_hook.jar|pdc_hook.jar|vehdata_hook.jar|cursor_hook.jar|\
        touchpad_widget.jar|wireless_resume.jar)
            ;;  # this project
        NavActiveIgnore.jar|navignore_audi.jar|navignore_vw.jar)
            NAVIGNORE="$NAVIGNORE $n" ;;
        carplay_hook.jar|carplay_hook_cn.jar)
            say "!! $n is another CarPlay mod (mib2q-carplay-rgi or a fork). Uninstall it first."
            CONFLICT=1 ;;
        mhi2-*-hmi-prototype.jar|mhi2-*-vc-bridge.jar)
            say "!! $n belongs to MIBSI. Uninstall MIBSI first."
            CONFLICT=1 ;;
        *)
            UNKNOWN="$UNKNOWN $n" ;;
    esac
done

if [ -n "$UNKNOWN" ]; then
    say "!! Jars this installer does not know, in $JARS_DIR:"
    for n in $UNKNOWN; do say "!!   $n"; done
    if [ "$IGNORE_CONFLICTS" = "1" ]; then
        say "!! IGNORE_CONFLICTS is set - going on anyway."
    else
        say "!!   If they are another HMI or CarPlay mod, uninstall it first."
        say "!!   If you know they are harmless, run again with IGNORE_CONFLICTS=1"
        say "!!   (or an empty IGNORE_CONFLICTS file next to install.sh on the card)."
        CONFLICT=1
    fi
fi

[ "$CONFLICT" = "0" ] || die "another mod or an unexpected layout is in the way - see above"

# M.I.B.'s NavActiveIgnore replaces org.dsi.ifc.carplay.AppState so that every
# app state and owner reads 0, and the HMI loses track of what CarPlay owns.
# It is switched off further down by a rename that lsd.sh no longer picks up;
# uninstall.sh puts it back.
if [ -n "$NAVIGNORE" ]; then
    say "M.I.B. NavActiveIgnore found:$NAVIGNORE - it will be switched off (uninstall puts it back)"
else
    say "ok: no other mods found"
fi

# ---------------------------------------------------------------- writable
say ""
say "--- remounting partitions read-write ---"
mount -uw /mnt/app 2>/dev/null
mount -uw /mnt/system 2>/dev/null
touch /mnt/app/.rwtest 2>/dev/null || die "/mnt/app is not writable"
rm -f /mnt/app/.rwtest
touch /mnt/system/.rwtest 2>/dev/null || die "/mnt/system is not writable"
rm -f /mnt/system/.rwtest
say "ok: /mnt/app and /mnt/system are writable"

# ---------------------------------------------------------------- backup
say ""
say "--- backups ---"
# The config's backup is what uninstall restores, so it has to be the config
# as it is without our hook - and it has to follow the firmware: one kept
# from before a firmware update would put the old firmware's file back.  So
# it is refreshed whenever the config on the unit carries no hook of ours, and
# never taken from one that does (a hook added by hand before the first run).
if grep "libcarplay_hook.so" "$CFG" > /dev/null 2>&1; then
    if [ -f "$CFG.orig" ]; then
        say "backup already present: $CFG.orig (kept, not overwritten)"
    else
        say "no backup taken: $CFG already carries the hook; uninstall strips it line by line"
    fi
else
    cp -p "$CFG" "$CFG.orig.new" && mv "$CFG.orig.new" "$CFG.orig" \
        || { rm -f "$CFG.orig.new"; die "could not back up $CFG"; }
    say "backed up: $CFG -> $CFG.orig"
fi

for n in $NAVIGNORE; do
    mv "$JARS_DIR/$n" "$JARS_DIR/$n.carplay-off" || die "could not switch off $JARS_DIR/$n"
    say "switched off: $JARS_DIR/$n -> $n.carplay-off"
done
# The jars and the .so are new files - nothing stock is replaced, so an
# uninstall is just deleting them again.

# ---------------------------------------------------------------- copy
# is_elf FILE - true only when FILE starts with the ELF magic.  Positive
# evidence of a binary: "not a script" is not enough to act on, a shim taken
# for the real mm-ipod and copied aside would then exec itself for ever.
is_elf() {
    _l=""
    IFS= read -r _l < "$1" 2>/dev/null
    case "$_l" in ?ELF*) return 0 ;; esac
    return 1
}

# put_file SRC DEST MODE - copy beside the target, then rename over it.
# On an upgrade the HMI has the old jar open and dio_manager the old .so
# mapped: a plain cp writes through the file a running process is using, and
# one cut short leaves half a jar on the classpath.  rename() swaps the
# directory entry instead; whoever holds the old file keeps it until the
# reboot.  lsd.sh takes *.jar and *.zip only, so a leftover .new is inert.
put_file() {
    cp "$1" "$2.new" || { rm -f "$2.new"; return 1; }
    chmod "$3" "$2.new" && mv "$2.new" "$2" || { rm -f "$2.new"; return 1; }
}

say ""
say "--- copying files ---"
[ -d "$JARS_DIR" ] || mkdir -p "$JARS_DIR" || die "could not create $JARS_DIR"
[ -d "$LIB_DIR" ] || mkdir -p "$LIB_DIR" || die "could not create $LIB_DIR"

# Modes are set explicitly: on the M.I.B. path the source is a FAT32 card,
# which carries no Unix modes, and lsd skips an unreadable jar without a word.
put_file "$BIN_DIR/dpad_hook.jar" "$JARS_DIR/dpad_hook.jar" 755 || die "copy dpad_hook.jar failed"
put_file "$BIN_DIR/coverart_hook.jar" "$JARS_DIR/coverart_hook.jar" 755 || die "copy coverart_hook.jar failed"

# The hook goes in via rename, not a plain cp over the top. On an upgrade
# dio_manager may be running right now with the old .so mapped, and writing
# through that file would be modifying a live process image. rename() swaps
# the directory entry instead: the running process keeps the inode it mapped
# and picks up the new one when it is next started.
# With wireless CarPlay the hook is its own build: it carries the wireless
# session's audio and the bridge to the daemon as well.
HOOK_SRC=$BIN_DIR/libcarplay_hook.so
[ "$WL" = "1" ] && HOOK_SRC=$WL_PAY/lib/libcarplay_hook.so
cp "$HOOK_SRC" "$SO_DEST.new" || die "copy libcarplay_hook.so failed"
chmod 755 "$SO_DEST.new" || die "could not set the mode of $SO_DEST.new"
mv "$SO_DEST.new" "$SO_DEST" || die "could not put libcarplay_hook.so in place"

# Set the modes explicitly. cp gives whatever the umask and the source
# filesystem happen to produce - and on the M.I.B. path the source is a FAT32
# card, which carries no Unix modes at all. Every stock file in the jars
# directory is world-readable (-rwxrwxrwx root:root), so an unreadable jar
# would simply be skipped by lsd with no error anywhere.
chmod 755 "$JARS_DIR/dpad_hook.jar" "$JARS_DIR/coverart_hook.jar" "$SO_DEST" \
    || die "could not set the modes of the jars and libcarplay_hook.so"

say "ok: $JARS_DIR/dpad_hook.jar"
say "ok: $JARS_DIR/coverart_hook.jar"
# The sensors popup's background without the black strip under its frame,
# used only over CarPlay. Only the 800-px HMI has it (AU37x); elsewhere the
# directory is missing and the stock background stays.
PDC_BG_DIR=/mnt/app/eso/hmi/lsd/images/HMIEarlyAppsEvoHighScale
if [ "$PDC" = "1" ]; then
    put_file "$BIN_DIR/$PDC_JAR" "$PDC_STASH" 644 || die "copy $PDC_JAR failed"
    if [ -f "$PDC_LIVE" ]; then
        put_file "$BIN_DIR/$PDC_JAR" "$PDC_LIVE" 755 || die "copy $PDC_JAR failed"
        say "ok: parking popup beside CarPlay - on, as it was (CarPlay settings switch it off)"
    else
        say "ok: parking popup beside CarPlay - off (switch it on in the CarPlay settings)"
    fi
    if [ -d "$PDC_BG_DIR" ] && [ -f "$BIN_DIR/2199999.png" ]; then
        cp "$BIN_DIR/2199999.png" "$PDC_BG_DIR/2199999.png" && chmod 644 "$PDC_BG_DIR/2199999.png" \
            && say "ok: $PDC_BG_DIR/2199999.png" || say "!! could not copy the parking popup background"
    fi
else
    if [ -f "$PDC_LIVE" ]; then
        rm -f "$PDC_LIVE" && say "removed: $PDC_LIVE (parking popup left out)" \
            || say "!! could not remove $PDC_LIVE"
    fi
    rm -f "$PDC_STASH" "$PDC_BG_DIR/2199999.png" 2>/dev/null
fi
if [ "$CURSOR" = "1" ]; then
    put_file "$BIN_DIR/$CURSOR_JAR" "$JARS_DIR/cursor_hook.jar" 755 || die "copy $CURSOR_JAR failed"
    put_file "$BIN_DIR/cursor_render" "$LIB_DIR/cursor_render" 755 || die "copy cursor_render failed"
    put_file "$BIN_DIR/cursor_sup.sh" "$LIB_DIR/cursor_sup.sh" 755 || die "copy cursor_sup.sh failed"
    say "ok: touchpad cursor (switch it on in the CarPlay settings)"
    if [ "$TOUCHPAD" = "1" ]; then
        put_file "$BIN_DIR/$TOUCHPAD_JAR" "$JARS_DIR/touchpad_widget.jar" 755 \
            || die "copy touchpad_widget.jar failed"
        say "ok: two-finger drag and pinch under the cursor"
    else
        rm -f "$JARS_DIR/touchpad_widget.jar" 2>/dev/null
    fi
else
    rm -f "$JARS_DIR/touchpad_widget.jar" 2>/dev/null
    for f in "$JARS_DIR/cursor_hook.jar" "$LIB_DIR/cursor_render" "$LIB_DIR/cursor_sup.sh"; do
        [ -f "$f" ] && { rm -f "$f" && say "removed: $f" || say "!! could not remove $f"; }
    done
    rm -f /mnt/app/carplay_cursor 2>/dev/null
fi
say "ok: $SO_DEST"

# ---------------------------------------------------------------- config
# The carplay child's env line is unique in the file:
#   "envs":["LD_LIBRARY_PATH=...", "IPL_CONFIG_DIR_DIO_MANAGER=/etc/eso/production"],
# We append our LD_PRELOAD to that array. Line-based, because the unit has no
# sed and no awk; the file is written one key per line, so this is safe.
# Should the array be written one entry per line, the IPL entry last and the
# closing bracket on a line of its own, the entry goes after it with no
# bracket.
say ""
say "--- smartphone_integrator.json ---"

# NOTE: do NOT test for LD_PRELOAD across the whole file. Stock already has one,
# on a different child ("LD_PRELOAD=/eso/lib/libsystemtime_hack.so"), so a
# file-wide test always says "already patched" and the hook silently never
# gets preloaded. The only question that matters is whether OUR entry is on
# the carplay child's env line.
if grep "libcarplay_hook.so" "$CFG" > /dev/null 2>&1; then
    say "our LD_PRELOAD is already on the carplay child - leaving the config alone"
else
    # Built in a copy made with cp -p, so it has the config's own mode and
    # owner, and renamed over the config at the end: the config is either the
    # old file or the whole new one, never one cut short by a failed write.
    NEW=$CFG.new
    cp -p "$CFG" "$NEW" || die "cannot write $NEW"
    : > "$NEW" || die "cannot write $NEW"
    HITS=0
    CONFLICT=0
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            *IPL_CONFIG_DIR_DIO_MANAGER*)
                HITS=$((HITS + 1))
                case "$line" in
                    *LD_PRELOAD*)
                        # Someone else already preloads into dio_manager. Two
                        # LD_PRELOAD entries in one array is not something to
                        # guess at - stop and let a human look.
                        CONFLICT=1
                        echo "$line" >> "$NEW"
                        ;;
                    *"]"*)
                        # Whatever follows the bracket is kept as it was (a
                        # comma on stock; none if the array ends the object).
                        head=${line%%"]"*}
                        tail=${line#*"]"}
                        echo "$head, \"LD_PRELOAD=$SO_DEST\"]$tail" >> "$NEW"
                        ;;
                    *,)
                        echo "$line \"LD_PRELOAD=$SO_DEST\"," >> "$NEW"
                        ;;
                    *)
                        echo "$line, \"LD_PRELOAD=$SO_DEST\"" >> "$NEW"
                        ;;
                esac
                ;;
            *)
                echo "$line" >> "$NEW"
                ;;
        esac
    done < "$CFG"

    if [ "$HITS" != "1" ]; then
        rm -f "$NEW"
        die "expected exactly 1 carplay env line, found $HITS - config not touched"
    fi
    if [ "$CONFLICT" = "1" ]; then
        rm -f "$NEW"
        die "the carplay child already has an LD_PRELOAD of its own - config not touched, add ours by hand"
    fi
    grep "libcarplay_hook.so" "$NEW" > /dev/null 2>&1 || {
        rm -f "$NEW"
        die "patched config does not contain the hook - config not touched"
    }

    mv "$NEW" "$CFG" || { rm -f "$NEW"; die "could not replace $CFG - it is unchanged"; }
    say "ok: LD_PRELOAD=$SO_DEST added to the carplay child"
fi

# ---------------------------------------------------------------- route guidance
if [ "$RGI" != "0" ]; then
    say ""
    say "--- route guidance (RGI) ---"

    put_file "$BIN_DIR/rgd_hook.jar" "$RGD_JAR" 755 || die "copy rgd_hook.jar failed"
    say "ok: $RGD_JAR"

    cp "$BIN_DIR/librgd_hook.so" "$RGD_SO.new" || die "copy librgd_hook.so failed"
    chmod 755 "$RGD_SO.new" || die "could not set the mode of $RGD_SO.new"
    mv "$RGD_SO.new" "$RGD_SO" || die "could not put librgd_hook.so in place"
    say "ok: $RGD_SO"

    # The renderer. A process of its own: it draws the maneuver live into a
    # window of its own that the cluster composites over the head unit's map,
    # and the jar above tells it what to draw.
    cp "$BIN_DIR/maneuver_render" "$RENDER.new" || die "copy maneuver_render failed"
    chmod 755 "$RENDER.new" || die "could not set the mode of $RENDER.new"
    mv "$RENDER.new" "$RENDER" || die "could not put maneuver_render in place"
    say "ok: $RENDER"

    cp "$BIN_DIR/flag_atlas.rgba" "$ATLAS" || die "copy flag_atlas.rgba failed"
    cp "$BIN_DIR/rgd_blank.png" "$BLANK" || die "copy rgd_blank.png failed"
    chmod 644 "$ATLAS" "$BLANK" || die "could not set the modes of the pictures"
    say "ok: $ATLAS"
    # A fully transparent bitmap. The HMI creates the overlay displayable from
    # it before the renderer has drawn anything; with no readable bitmap there
    # the displayable does not exist and the cluster overlay never appears.
    say "ok: $BLANK"

    # Compiled shaders. This firmware ships no GLSL compiler at all - the GL
    # driver looks for a plugin that is not in the image - so the renderer loads
    # its shaders as platform binaries instead of compiling them. Without these
    # it cannot draw.
    [ -d "$SHADER_DIR" ] || mkdir -p "$SHADER_DIR" || die "could not create $SHADER_DIR"
    for s in $SHADERS; do
        cp "$BIN_DIR/shaders/$s.bin" "$SHADER_DIR/$s.bin" || die "copy $s.bin failed"
    done
    chmod 644 "$SHADER_DIR"/*.bin || die "could not set the modes in $SHADER_DIR"
    say "ok: $SHADER_DIR"

    # The supervisor keeps exactly one renderer alive. Started by the shim
    # below, so it comes up with the CarPlay session and goes with the ignition.
    cat > "$SUPERVISOR.new" <<'SUP'
#!/bin/sh
# Keeps exactly one maneuver_render alive. Started in the background by the
# mm-ipod shim; exits when /mnt/app/rgd_disable appears.
BIN=/mnt/app/eso/hmi/lib/maneuver_render
LOG=/dev/null
# The lock lives in RAM on purpose: a reboot must clear it, and a stale lock
# from a hard power-off must not block the next start.
LOCK=/dev/shmem/rgd_render_sup.pid
# Two directories have to be searchable. /eso/lib holds libdisplayinit.so,
# which the renderer dlopens to create its window; the lib directory is its
# own, and being in it also lets it find flag_atlas.rgba and shaders/ by
# relative path.
LD_LIBRARY_PATH=/mnt/app/eso/hmi/lib:/eso/lib:$LD_LIBRARY_PATH
export LD_LIBRARY_PATH
cd /mnt/app/eso/hmi/lib 2>/dev/null

[ -f /mnt/app/rgd_disable ] && exit 0

if [ -f "$LOCK" ]; then
    read old < "$LOCK"
    # kill -0 only probes, it does not signal. A live pid means a supervisor is
    # already running and this invocation has nothing to do.
    if [ -n "$old" ] && kill -0 "$old" 2>/dev/null; then exit 0; fi
fi
echo $$ > "$LOCK"

# The CarPlay map in the cluster rides the same start: its own script decides
# whether to run (it is installed and switched on) and keeps itself single.
[ -x /mnt/app/eso/hmi/lib/altscreen_sup.sh ] && /mnt/app/eso/hmi/lib/altscreen_sup.sh &
# The touchpad cursor likewise, when it is installed and switched on.
[ -x /mnt/app/eso/hmi/lib/cursor_sup.sh ] && /mnt/app/eso/hmi/lib/cursor_sup.sh &

while [ ! -f /mnt/app/rgd_disable ]; do
    "$BIN" >> "$LOG" 2>&1
    # A crash loop must not spin on flash writes.
    sleep 2
done
rm -f "$LOCK"
SUP
    chmod 755 "$SUPERVISOR.new" || die "could not set the mode of $SUPERVISOR.new"
    mv "$SUPERVISOR.new" "$SUPERVISOR" || die "could not install $SUPERVISOR"
    say "ok: $SUPERVISOR"

    # The cluster layout is read from the head unit itself; the marker that
    # forced the sport one (the SPORT option up to v1.2.5) goes.  The arrival
    # time first and route guidance left to the phone are rows of the CarPlay
    # settings, and an install leaves them as they are.
    if [ -f /mnt/app/rgd_sport ]; then
        rm -f /mnt/app/rgd_sport && say "removed: /mnt/app/rgd_sport (the layout follows the cluster again)"
    fi

    # The maneuver symbol goes to a head-up display always now; the HUD
    # option's marker from v1.1.15 means nothing any more.
    rm -f /mnt/app/rgd_keep_bap_symbol

    # The shim.  mm-ipod is started by usblauncher out of a config on flash,
    # which we do not touch; instead the binary on /mnt/app is replaced by a
    # script that preloads the hook and execs the real one.  The real binary
    # keeps the name mm-ipod under rgd_real/, because the hook gates on
    # argv[0]'s basename.
    if [ ! -f "$SBIN/mm-ipod" ]; then
        die "$SBIN/mm-ipod not found - unexpected firmware layout"
    fi
    if [ ! -f "$SBIN/rgd_real/mm-ipod" ]; then
        mkdir -p "$SBIN/rgd_real" || die "could not create $SBIN/rgd_real"
        cp -p "$SBIN/mm-ipod" "$SBIN/rgd_real/mm-ipod" || die "could not copy mm-ipod aside"
        cp -p "$SBIN/mm-ipod" "$SBIN/mm-ipod.orig" || die "could not back up mm-ipod"
        say "saved the original mm-ipod ($SBIN/mm-ipod.orig)"
    elif ! is_elf "$SBIN/mm-ipod"; then
        say "shim already installed - refreshing it"
    else
        # rgd_real/ is there but mm-ipod is a binary again: a firmware update
        # or a restore by hand put it back.  That binary is the one to run
        # from now on - the copy kept aside is the old firmware's.
        cp -p "$SBIN/mm-ipod" "$SBIN/rgd_real/mm-ipod.new" \
            && mv "$SBIN/rgd_real/mm-ipod.new" "$SBIN/rgd_real/mm-ipod" \
            || die "could not copy the new mm-ipod aside"
        cp -p "$SBIN/mm-ipod" "$SBIN/mm-ipod.orig" || die "could not back up mm-ipod"
        say "mm-ipod was replaced since the last install - saved the new one ($SBIN/mm-ipod.orig)"
    fi

    cat > "$SBIN/mm-ipod.new" <<'SHIM'
#!/bin/sh
# Route-guidance shim.  The real binary is in rgd_real/ under its own name so
# argv[0] stays "mm-ipod" - the hook gates on that.
# Off switch: touch /mnt/app/rgd_disable, then reboot.
# The cluster renderer is a process of its own, and this shim is the one thing
# that already runs exactly when a CarPlay session starts.  Its supervisor is a
# singleton, so a second mm-ipod does not stack copies.  Started BEFORE the
# preload is set: the hook is for mm-ipod alone, and set first it was loaded
# into the supervisor, both renderers and every sleep they run.
[ -f /mnt/app/rgd_disable ] || [ ! -x /mnt/app/eso/hmi/lib/rgd_render_sup.sh ] || \
    /mnt/app/eso/hmi/lib/rgd_render_sup.sh &
if [ ! -f /mnt/app/rgd_disable ]; then
    LD_PRELOAD=/mnt/app/eso/hmi/lib/librgd_hook.so
    export LD_PRELOAD
fi
exec /mnt/app/armle/usr/sbin/rgd_real/mm-ipod "$@"
SHIM
    chmod 755 "$SBIN/mm-ipod.new" || die "could not set the mode of $SBIN/mm-ipod.new"
    mv "$SBIN/mm-ipod.new" "$SBIN/mm-ipod" || die "could not install the shim"
    say "ok: $SBIN/mm-ipod (shim)"
fi

# ---------------------------------------------------------------- altscreen
if [ "$ALTSCREEN" != "0" ]; then
    say ""
    say "--- CarPlay map in the cluster ---"
    cp "$BIN_DIR/altscreen_render" "$ALT_RENDER.new" || die "copy altscreen_render failed"
    chmod 755 "$ALT_RENDER.new" || die "could not set the mode of $ALT_RENDER.new"
    mv "$ALT_RENDER.new" "$ALT_RENDER" || die "could not put altscreen_render in place"
    say "ok: $ALT_RENDER"

    cp "$BIN_DIR/altscreen_sup.sh" "$ALT_SUP.new" || die "copy altscreen_sup.sh failed"
    chmod 755 "$ALT_SUP.new" || die "could not set the mode of $ALT_SUP.new"
    mv "$ALT_SUP.new" "$ALT_SUP" || die "could not put altscreen_sup.sh in place"
    say "ok: $ALT_SUP"

    [ -d "$ALT_SHADER_DIR" ] || mkdir -p "$ALT_SHADER_DIR" || die "could not create $ALT_SHADER_DIR"
    for s in $ALT_SHADERS; do
        cp "$BIN_DIR/altscreen_shaders/$s.bin" "$ALT_SHADER_DIR/$s.bin" || die "copy $s.bin failed"
    done
    chmod 644 "$ALT_SHADER_DIR"/*.bin || die "could not set the modes in $ALT_SHADER_DIR"
    say "ok: $ALT_SHADER_DIR"

    touch "$ALT_ON" || die "could not create $ALT_ON"
    say "ok: switched on"
    [ -f "$ALT_FORCE" ] && say "kept: offered to wireless adapters too (a row of the CarPlay settings)"
else
    # Left out on purpose (RGI=0, which it rides on): take away
    # whatever an earlier install put there, so nothing of it keeps running.
    if [ -f "$ALT_ON" ] || [ -f "$ALT_RENDER" ] || [ -d "$ALT_SHADER_DIR" ]; then
        say ""
        say "--- CarPlay map in the cluster: removing an earlier install ---"
        rm -f "$ALT_ON" "$ALT_SUP" "$ALT_RENDER" "$ALT_FORCE" /mnt/app/altscreen_cluster_off
        if [ -d "$ALT_SHADER_DIR" ]; then
            rm -f "$ALT_SHADER_DIR"/*.bin 2>/dev/null
            rm -r "$ALT_SHADER_DIR" 2>/dev/null
        fi
        say "ok: removed"
    fi
fi

# ---------------------------------------------------------------- wireless CarPlay
# wl_build NAME STOCK DEST - the stock file with the release's byte ranges
# written over it.  list: "stock_size patched_size", then "offset length" per
# range, each range in <offset>.bin.  Built beside DEST and renamed over it.
wl_build() {
    _d=$WL_PAY/patch/$1
    read -r _ss _ps < "$_d/list"
    [ "$(fsize "$2")" = "$_ss" ] || return 1
    cp "$2" "$3.new" || return 1
    _first=1
    while read -r _o _l; do
        [ "$_first" = "1" ] && { _first=0; continue; }
        [ -n "$_o" ] || continue
        dd if="$_d/$_o.bin" of="$3.new" bs=1 seek="$_o" conv=notrunc 2>/dev/null || { rm -f "$3.new"; return 1; }
    done < "$_d/list"
    [ "$(fsize "$3.new")" = "$_ps" ] || { rm -f "$3.new"; return 1; }
    chmod 755 "$3.new" && mv "$3.new" "$3" || { rm -f "$3.new"; return 1; }
}

# wl_keep_stock FILE STOCK_SIZE - FILE.carplay-stock holds the stock file.
wl_keep_stock() {
    if [ "$(fsize "$1")" = "$2" ]; then
        cp -p "$1" "$1.carplay-stock.new" && mv "$1.carplay-stock.new" "$1.carplay-stock" \
            || { rm -f "$1.carplay-stock.new"; return 1; }
    fi
    [ "$(fsize "$1.carplay-stock")" = "$2" ]
}

# wl_mfi_chip - MFI_CHIP=present|absent|unknown: does Apple's authentication
# chip answer?  It sits behind the USB hub of a CarPlay-capable USB module and
# is reached as /dev/i2c8, which only the mmx node has, while the M.I.B. menu
# runs this script on rcc: hence `on -f mmx`.  The daemon reads the chip's
# certificate and writes nothing.  Judged by its words, not by an exit status
# that has to come back across nodes; anything unexpected is "unknown".
MFI_CHIP=unknown
wl_mfi_chip() {
    _mo=/tmp/carplay_mfi_probe.txt
    : > "$_mo" 2>/dev/null || return 0
    on -f mmx sh -c "LD_LIBRARY_PATH=/lib:/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib; export LD_LIBRARY_PATH; exec $WL_H/wireless-daemon --probe-mfi" \
        > "$_mo" 2>&1 &
    _mp=$!
    # Its own retries end after about 4 s; a stuck driver must not hold us.
    _mi=0
    while [ "$_mi" -lt 10 ] && kill -0 "$_mp" 2>/dev/null; do
        sleep 1
        _mi=$((_mi+1))
    done
    kill "$_mp" 2>/dev/null
    if grep -q "hardware MFi chip present" "$_mo"; then
        MFI_CHIP=present
    elif grep -q -E "open MFi I2C failed: errno (2|6|19)([^0-9]|$)|MFi I2C read 0x|invalid MFi certificate length" "$_mo"; then
        MFI_CHIP=absent
    fi
    cat "$_mo" >> "$LOG" 2>/dev/null
    rm -f "$_mo"
}

# wl_mfi_files - a car without the chip can authenticate with a certificate
# and key of the owner's, put on the card as mod/carplay/mfi/certificate.p7b and
# identity.pk8.  None come with the mod.  The daemon checks that they are a
# pair before anything uses them.  MFI_FILES=1: they are in place.
WL_MFI=$WL_H/mfi
MFI_FILES=0
wl_mfi_files() {
    if [ -f "$SRC_DIR/mfi/certificate.p7b" ] && [ -f "$SRC_DIR/mfi/identity.pk8" ]; then
        rm -r "$WL_MFI.new" 2>/dev/null
        mkdir -p "$WL_MFI.new" && chmod 700 "$WL_MFI.new" \
            && put_file "$SRC_DIR/mfi/certificate.p7b" "$WL_MFI.new/certificate.p7b" 600 \
            && put_file "$SRC_DIR/mfi/identity.pk8" "$WL_MFI.new/identity.pk8" 600 \
            || { rm -r "$WL_MFI.new" 2>/dev/null; say "!! could not copy the authentication files"; return 1; }
        _mo=/tmp/carplay_mfi_check.txt
        on -f mmx sh -c "LD_LIBRARY_PATH=/lib:/mnt/app/root/lib-target:/eso/lib:/mnt/app/usr/lib:/mnt/app/armle/lib:/mnt/app/armle/lib/dll:/mnt/app/armle/usr/lib; CP_MFI_CERT_FILE=$WL_MFI.new/certificate.p7b; CP_MFI_KEY_FILE=$WL_MFI.new/identity.pk8; export LD_LIBRARY_PATH CP_MFI_CERT_FILE CP_MFI_KEY_FILE; exec $WL_H/wireless-daemon --check-mfi" \
            > "$_mo" 2>&1
        cat "$_mo" >> "$LOG" 2>/dev/null
        if grep -q "mfi-check. valid" "$_mo"; then
            rm -r "$WL_MFI" 2>/dev/null
            mv "$WL_MFI.new" "$WL_MFI" || { say "!! could not put the authentication files in place"; return 1; }
            say "ok: authentication files from the card installed"
        else
            rm -r "$WL_MFI.new" 2>/dev/null
            say "!! the authentication files in mod/carplay/mfi are not a valid pair - not installed"
        fi
        rm -f "$_mo"
    elif [ -f "$SRC_DIR/mfi/certificate.p7b" ] || [ -f "$SRC_DIR/mfi/identity.pk8" ]; then
        say "!! mod/carplay/mfi needs both certificate.p7b and identity.pk8 - not installed"
    fi
    [ -f "$WL_MFI/certificate.p7b" ] && [ -f "$WL_MFI/identity.pk8" ] && MFI_FILES=1
}

wl_mfi_warn() {
    say "!! WARNING: Apple's authentication chip did not answer."
    say "!! Wireless CarPlay will not connect without it.  The chip is reached"
    say "!! through a CarPlay-capable USB module: keep one connected to the MMI"
    say "!! (no phone in it is needed).  A charge-only USB port has no chip."
}

if [ "$WL" = "1" ]; then
    say ""
    say "--- wireless CarPlay ---"
    touch "$WL_PART" || die "could not create $WL_PART"
    sync
    wl_keep_stock "$WL_BT" "$WL_BT_STOCK" || die "could not keep the stock btstack aside"
    wl_keep_stock "$WL_SI" "$WL_SI_STOCK" || die "could not keep the stock smartphone_integrator aside"
    sync
    say "ok: stock copies $WL_BT.carplay-stock, $WL_SI.carplay-stock"

    mkdir -p "$WL_H/conf" "$WL_SIW" || die "could not create $WL_H and $WL_SIW"
    for f in "$WL_PAY"/hooks/*; do
        put_file "$f" "$WL_H/${f##*/}" 755 || die "copy ${f##*/} failed"
    done
    put_file "$WL_PAY/si/libsi_adapter.so" "$WL_SIW/libsi_adapter.so" 755 || die "copy libsi_adapter.so failed"
    put_file "$WL_PAY/si/wifi_visible" "$WL_SIW/wifi_visible" 755 || die "copy wifi_visible failed"
    wl_build "$WL_SI_PATCH" "$WL_SI.carplay-stock" "$WL_SIW/smartphone_integrator" \
        || die "could not build the patched smartphone_integrator"
    say "ok: $WL_H, $WL_SIW"

    # The daemon wants iap2.accessoryIdentification.displayName, which the
    # stock dio_manager.json lacks; it reads a copy with the field added.  CN
    # P0727 and A3 P3620 have no accessoryIdentification at all: the whole
    # block, with the manufacturer the later builds of their region name.
    WL_ID='s/"accessoryIdentification":{/"accessoryIdentification":{ "displayName":"AUDI MMI",/'
    WL_MAKER=AISIN; WL_VER=MHI2_CN_AU37x_P0727
    case "$FW" in MHI2_ER_AU37[xX]_P3620*) WL_MAKER=HARMAN; WL_VER=MHI2_ER_AU37x_P3620 ;; esac
    grep -q accessoryIdentification /etc/eso/production/dio_manager.json || \
        WL_ID='s/"iap2":{/"iap2":{ "accessoryIdentification":{ "displayName":"AUDI MMI", "manufacturer":"'"$WL_MAKER"'", "firmwareVersion":"'"$WL_VER"'" },/'
    LD_LIBRARY_PATH=/mnt/app/armle/lib:/mnt/app/armle/usr/lib /mnt/app/armle/usr/bin/sed "$WL_ID" \
        /etc/eso/production/dio_manager.json > "$WL_H/conf/dio_manager.json.new" \
        && grep -q displayName "$WL_H/conf/dio_manager.json.new" \
        && mv "$WL_H/conf/dio_manager.json.new" "$WL_H/conf/dio_manager.json" \
        || { rm -f "$WL_H/conf/dio_manager.json.new"; die "could not write $WL_H/conf/dio_manager.json"; }

    # The programs themselves, last of the /mnt/app part: btstack patched in
    # place, smartphone_integrator replaced by a launcher that starts the
    # patched copy in $WL_SIW with the adapter.
    wl_build "$WL_BT_PATCH" "$WL_BT.carplay-stock" "$WL_BT" || die "could not build the patched btstack"
    put_file "$WL_PAY/si/si_startup" "$WL_SI" 755 || die "could not put the smartphone_integrator launcher in place"
    put_file "$WL_PAY/lib/librgd_wireless.so" "$LIB_DIR/librgd_wireless.so" 755 || die "copy librgd_wireless.so failed"
    put_file "$BIN_DIR/$WL_RESUME_JAR" "$JARS_DIR/wireless_resume.jar" 755 || die "copy $WL_RESUME_JAR failed"
    say "ok: btstack, smartphone_integrator, $LIB_DIR/librgd_wireless.so, $JARS_DIR/wireless_resume.jar"

    mkdir -p /mnt/persist/carplay/pairing && chmod 700 /mnt/persist/carplay /mnt/persist/carplay/pairing \
        || say "!! could not create /mnt/persist/carplay/pairing - phones may have to pair again"
    touch /mnt/app/carplay_wireless /mnt/app/carplay_bt_keep || die "could not create the wireless markers"

    # Flash: the hotspot's firewall rules and the start line in boot.sh.
    for p in $WL_PF; do
        _pf=$(wl_pf "$p") || die "/mnt/system/etc/$p: stock profile not recognised"
        _pf_sz=${_pf%% *}
        _pf_dir=${_pf#* }
        wl_keep_stock "/mnt/system/etc/$p" "$_pf_sz" || die "could not keep /mnt/system/etc/$p aside"
        put_file "$WL_PAY/pf/$_pf_dir/$p" "/mnt/system/etc/$p" 755 || die "could not put /mnt/system/etc/$p in place"
    done
    PATH=$PATH:/mnt/app/armle/usr/bin sh "$WL_H/rc_local_manage.sh" install \
        /mnt/app/root/rc.local /mnt/system/etc/boot/boot.sh >> "$LOG" 2>&1 \
        || die "could not add the start line to /mnt/system/etc/boot/boot.sh"
    rm -f "$WL_PART" || die "could not remove $WL_PART"
    say "ok: firewall profiles and the start line in boot.sh (stock copies *.carplay-stock)"

    # The hotspot has to announce its name for the phone to find it.  Not fatal.
    if "$WL_SIW/wifi_visible" --ssid-visible 1 --flush-db 1 >> "$LOG" 2>&1; then
        say "ok: the hotspot announces its name"
    else
        say "note: could not check that the hotspot announces its name (the MMI did not answer) - not needed if it does"
    fi

    # Only a warning: the module may be plugged in later.
    wl_mfi_chip
    case "$MFI_CHIP" in
        present)
            say "ok: Apple's authentication chip answers"
            # The chip is the better one: files of an earlier install go.
            [ -d "$WL_MFI" ] && rm -r "$WL_MFI" 2>/dev/null
            [ -d "$SRC_DIR/mfi" ] && say "note: mod/carplay/mfi on the card is not needed, the chip is used"
            ;;
        absent)
            wl_mfi_files
            if [ "$MFI_FILES" = "1" ]; then
                say "ok: no authentication chip in this car, wireless CarPlay uses the installed files"
            else
                wl_mfi_warn
            fi
            ;;
        *)  say "note: could not check for Apple's authentication chip"
            [ -d "$SRC_DIR/mfi" ] && say "note: mod/carplay/mfi was left alone for that reason - run the install again"
            ;;
    esac
elif [ "$WIRELESS_CARPLAY" = "0" ] && [ "$WL_INSTALLED" = "1" ]; then
    say ""
    say "--- wireless CarPlay: removing it ---"
    # The programs first: with them stock, nothing of the rest is started.
    for f in "$WL_BT" "$WL_SI"; do
        if [ -f "$f.carplay-stock" ]; then
            put_file "$f.carplay-stock" "$f" 755 && rm -f "$f.carplay-stock" \
                && say "restored $f" || die "could not restore $f"
        fi
    done
    # What cannot be put back now keeps the markers and the hooks, so that the
    # next run goes on from here.
    WL_LEFT=0
    if [ -f "$WL_H/rc_local_manage.sh" ]; then
        PATH=$PATH:/mnt/app/armle/usr/bin sh "$WL_H/rc_local_manage.sh" rollback \
            /mnt/app/root/rc.local /mnt/system/etc/boot/boot.sh >> "$LOG" 2>&1 \
            && say "restored /mnt/system/etc/boot/boot.sh" \
            || { WL_LEFT=1; say "!! could not restore boot.sh - see the log"; }
    fi
    for p in $WL_PF; do
        if [ -f "/mnt/system/etc/$p.carplay-stock" ]; then
            cp -p "/mnt/system/etc/$p.carplay-stock" "/mnt/system/etc/$p.new" \
                && mv "/mnt/system/etc/$p.new" "/mnt/system/etc/$p" && rm -f "/mnt/system/etc/$p.carplay-stock" \
                && say "restored /mnt/system/etc/$p" \
                || { WL_LEFT=1; rm -f "/mnt/system/etc/$p.new"; say "!! could not restore /mnt/system/etc/$p"; }
        fi
    done
    [ "$WL_LEFT" = "0" ] || die "wireless CarPlay is not fully removed - run this again with NO_WIRELESS_CARPLAY"
    # The *.new ones are half-written files an interrupted run left.
    for f in "$WL_PAY"/hooks/*; do rm -f "$WL_H/${f##*/}" "$WL_H/${f##*/}.new"; done
    for p in $WL_PF; do rm -f "/mnt/system/etc/$p.new" "/mnt/system/etc/$p.carplay-stock.new"; done
    rm -f "$WL_BT.new" "$WL_BT.carplay-stock.new" "$WL_SI.new" "$WL_SI.carplay-stock.new" \
          "$LIB_DIR/librgd_wireless.so.new" "$JARS_DIR/wireless_resume.jar.new"
    rm -r "$WL_H/mfi" 2>/dev/null
    rm -f "$WL_H/conf/dio_manager.json" "$WL_SIW/smartphone_integrator" "$WL_SIW/libsi_adapter.so" \
          "$WL_SIW/wifi_visible" "$LIB_DIR/librgd_wireless.so" "$JARS_DIR/wireless_resume.jar" \
          /mnt/app/carplay_wireless /mnt/app/carplay_wireless_off /mnt/app/carplay_car_internet \
      /mnt/persist/carplay/wifi_internet /mnt/app/carplay_bt_keep 2>/dev/null
    rm -r "$WL_H/conf" "$WL_SIW" 2>/dev/null
    rm -f "$WL_PART"
    say "ok: removed"
else
    rm -f "$JARS_DIR/wireless_resume.jar" "$LIB_DIR/librgd_wireless.so" 2>/dev/null
fi

# ---------------------------------------------------------------- RGI=0
# Route guidance left out of an install that had it: undo it the way
# uninstall.sh does - the shim first, so that mm-ipod starts stock even if
# anything after it fails - instead of leaving the old version running beside
# the new jars.
if [ "$RGI" = "0" ] && { [ -f "$RGD_JAR" ] || [ -f "$SBIN/rgd_real/mm-ipod" ]; }; then
    say ""
    say "--- route guidance: removing an earlier install (RGI=0) ---"
    # Beside it and then over it: a running mm-ipod keeps the file busy, and
    # writing into it fails with "cannot create".
    if [ -f "$SBIN/mm-ipod.orig" ]; then
        cp "$SBIN/mm-ipod.orig" "$SBIN/mm-ipod.new" && chmod 755 "$SBIN/mm-ipod.new" \
            && mv "$SBIN/mm-ipod.new" "$SBIN/mm-ipod" \
            && say "restored $SBIN/mm-ipod" || die "could not restore $SBIN/mm-ipod"
    elif [ -f "$SBIN/rgd_real/mm-ipod" ]; then
        cp "$SBIN/rgd_real/mm-ipod" "$SBIN/mm-ipod.new" && chmod 755 "$SBIN/mm-ipod.new" \
            && mv "$SBIN/mm-ipod.new" "$SBIN/mm-ipod" \
            && say "restored $SBIN/mm-ipod" || die "could not restore $SBIN/mm-ipod"
    fi
    for f in "$SUPERVISOR" "$RENDER" "$ATLAS" "$BLANK" "$RGD_JAR" "$RGD_SO"; do
        [ -f "$f" ] && { rm -f "$f" && say "removed: $f" || say "!! could not remove $f"; }
    done
    if [ -d "$SHADER_DIR" ]; then
        rm -f "$SHADER_DIR"/*.bin 2>/dev/null
        rm -r "$SHADER_DIR" 2>/dev/null
        say "removed: $SHADER_DIR"
    fi
fi

# Whether route guidance is installed or left out: the frames are nobody's.
# Upgrade from a release that drew maneuvers from pre-drawn pictures: about
# 90 MB of PNGs in three sets, which nothing reads any more. Explicit paths
# and explicit file names, never "rm -rf $VAR" - one empty variable there
# would take the whole lib directory with it.
if [ -d "$FRAMES_DIR" ]; then
    say "removing the old maneuver frames (~90 MB, no longer used)..."
    for stage in small large large_sport; do
        [ -d "$FRAMES_DIR/$stage" ] || continue
        rm -f "$FRAMES_DIR/$stage"/*.png "$FRAMES_DIR/$stage"/frames.idx 2>/dev/null
        # The unit has no rmdir, and its rm needs -r for a directory.
        rm -r "$FRAMES_DIR/$stage" 2>/dev/null
    done
    rm -r "$FRAMES_DIR" 2>/dev/null
    if [ -d "$FRAMES_DIR" ]; then
        say "note: $FRAMES_DIR is still there - its files are gone, the empty directory is harmless"
    else
        say "ok: removed $FRAMES_DIR"
    fi
fi

# The release, for the "About" block of the CarPlay settings screen.  Without
# a VERSION file (a run from a git checkout) an older number is taken away
# rather than left to name the wrong release.
if [ -n "${VERSION:-}" ]; then
    if echo "$VERSION" > /mnt/app/carplay_version; then
        say "ok: release $VERSION noted in /mnt/app/carplay_version"
    else
        say "!! could not write /mnt/app/carplay_version (the settings screen shows no version)"
    fi
else
    rm -f /mnt/app/carplay_version 2>/dev/null
fi

# Files earlier releases read or wrote and this one does not.
rm -f /mnt/app/carplay_verbose /mnt/app/carplay_log_persist \
      /mnt/app/rgd_hook.log /mnt/app/rgd_hook.log.prev /mnt/app/rgd_render.log 2>/dev/null

# ---------------------------------------------------------------- done
say ""
say "--- installed files ---"
ls -l "$JARS_DIR/dpad_hook.jar" "$JARS_DIR/coverart_hook.jar" "$SO_DEST" 2>&1 | while IFS= read -r l; do say "$l"; done
[ -f "$PDC_LIVE" ] && ls -l "$PDC_LIVE" 2>&1 | while IFS= read -r l; do say "$l"; done
if [ "$RGI" != "0" ]; then
    ls -l "$RGD_JAR" "$RGD_SO" "$RENDER" "$ATLAS" "$BLANK" "$SUPERVISOR" "$SBIN/mm-ipod" 2>&1 \
        | while IFS= read -r l; do say "$l"; done
    ls -l "$SHADER_DIR" 2>&1 | while IFS= read -r l; do say "$l"; done
fi
if [ "$ALTSCREEN" != "0" ]; then
    ls -l "$ALT_RENDER" "$ALT_SUP" "$ALT_SHADER_DIR" 2>&1 | while IFS= read -r l; do say "$l"; done
fi

say ""
say "--- flushing writes ---"
sync
sleep 2
sync

say ""
say "=== DONE ==="
say "REBOOT the unit for the patches to load."
say "Wait a few seconds first - the writes above must reach flash."
say ""
say "After the reboot, plug in an iPhone by cable."
if [ "$RGI" != "0" ]; then
    say ""
    say "Route guidance is installed and on.  Start a route in Apple Maps or"
    say "Google Maps on the phone and the maneuver appears in the cluster."
    say "To turn it off later, without uninstalling anything:"
    say "  touch /mnt/app/rgd_disable   (then reboot)"
    say "and to turn it back on, delete that file and reboot."
fi
if [ "$ALTSCREEN" != "0" ]; then
    say ""
    say "The CarPlay map is in the cluster in place of the stock one.  A long"
    say "press of the left steering-wheel roller swaps it for the stock map and"
    say "back; the choice is kept."
fi
if [ "$MFI_CHIP" = "absent" ] && [ "$MFI_FILES" = "0" ]; then
    say ""
    wl_mfi_warn
fi
say ""
say "This log: $LOG"
