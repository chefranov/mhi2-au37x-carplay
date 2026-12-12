#!/bin/sh
# Keeps one cursor_render alive while the touchpad cursor is switched on in the
# CarPlay settings (notes/carplay/63).  Started by rgd_render_sup.sh, so it
# comes up with the CarPlay session; the release copy, without a log.
LOCK=/dev/shmem/cursor_sup.pid
LD_LIBRARY_PATH=/eso/lib:$LD_LIBRARY_PATH
export LD_LIBRARY_PATH
[ -f /mnt/app/carplay_cursor ] || exit 0
if [ -f $LOCK ]; then
    read old < $LOCK
    if [ -n "$old" ] && kill -0 "$old" 2>/dev/null; then exit 0; fi
fi
echo $$ > $LOCK
while [ -f /mnt/app/carplay_cursor ] && [ ! -f /mnt/app/rgd_disable ]; do
    /mnt/app/eso/hmi/lib/cursor_render > /dev/null 2>&1
    sleep 2
done
rm -f $LOCK
