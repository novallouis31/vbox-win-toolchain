#!/bin/sh
# Construit et charge les modules noyau VirtualBox si possible.
set -e

if ! getent group vboxusers >/dev/null 2>&1; then
    groupadd --system vboxusers || true
fi

if [ -x /opt/VirtualBox/vboxdrv.sh ]; then
    if command -v gcc >/dev/null 2>&1 && [ -d "/lib/modules/$(uname -r)/build" ]; then
        /opt/VirtualBox/vboxdrv.sh setup || /opt/VirtualBox/vboxdrv.sh start || true
    else
        echo "VirtualBox : gcc ou les en-tetes noyau manquent, modules non compiles." >&2
        echo "Installez-les puis lancez : /sbin/rcvboxdrv setup" >&2
    fi
fi

if command -v udevadm >/dev/null 2>&1; then
    udevadm control --reload-rules 2>/dev/null || true
    udevadm trigger 2>/dev/null || true
fi
exit 0
