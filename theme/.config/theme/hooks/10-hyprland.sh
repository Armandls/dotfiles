#!/bin/bash
# hyprland: recarga bordes/sombra (modules/theme.lua) y hyprlock
[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] && hyprctl reload >/dev/null 2>&1
exit 0
