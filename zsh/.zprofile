# ~/.zprofile — solo shells de login (equivale a ~/.bash_profile)

# Sin display manager: si el login es en la consola física tty1 y todavía no
# hay una sesión gráfica, arranca Hyprland vía uwsm (mismo comando que usaba
# el .desktop de SDDM) y sustituye este shell por él (exec), para que al
# cerrar sesión getty@tty1 vuelva a mostrar un prompt de login limpio.
if [[ -z "$WAYLAND_DISPLAY" && "$(tty)" == /dev/tty1 ]]; then
    exec uwsm start -e -D Hyprland hyprland.desktop
fi
