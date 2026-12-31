#!/bin/bash
# kitty: SIGUSR1 = recargar configuración (relee current-theme.conf)
pgrep -x kitty >/dev/null && pkill -USR1 -x kitty
exit 0
