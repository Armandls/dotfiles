#!/bin/bash
# tmux: relee los colores del tema (la barra está en ~/.config/tmux/tmux.conf)
tmux has-session 2>/dev/null && tmux source-file "$HOME/.config/tmux/theme.conf"
exit 0
