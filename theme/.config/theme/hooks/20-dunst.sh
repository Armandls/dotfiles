#!/bin/bash
# dunst: relee dunstrc y dunstrc.d/10-theme.conf
pgrep -x dunst >/dev/null && dunstctl reload
exit 0
