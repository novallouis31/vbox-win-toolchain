#!/bin/sh
# Apres suppression : decharge les modules restants.
if [ -x /opt/VirtualBox/vboxdrv.sh ]; then
    /opt/VirtualBox/vboxdrv.sh stop 2>/dev/null || true
fi
exit 0
