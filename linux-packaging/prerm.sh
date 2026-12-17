#!/bin/sh
# Arrete les modules noyau avant suppression/mise a jour.
if [ -x /opt/VirtualBox/vboxdrv.sh ]; then
    /opt/VirtualBox/vboxdrv.sh stop 2>/dev/null || true
fi
exit 0
