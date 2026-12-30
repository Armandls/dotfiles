#!/bin/bash
# waybar: siempre vía el script con lock (ver CLAUDE.md, "Waybar singleton launch")
[ -n "$HYPRLAND_INSTANCE_SIGNATURE" ] || pgrep -x waybar >/dev/null || exit 0
"$HOME/.local/bin/waybar-restart.sh"
exit 0
