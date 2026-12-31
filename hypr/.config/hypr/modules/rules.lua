-- Reglas de ventana para Hyprland
-- Sintaxis: hl.window_rule({ name = ..., match = { ... }, <propiedad> })
-- El campo para forzar flotar es `float = true` (no `floating`).

-- Diálogos y portal GTK -> flotantes
hl.window_rule({
  name  = "float-dialogs",
  match = { class = "(xdg-desktop-portal-gtk|org.freedesktop.impl.portal.desktop.gtk)" },
  float = true,
})

-- Apps de ajustes / utilidades pequeñas -> flotantes
hl.window_rule({
  name  = "float-utils",
  match = { class = "(galculator|org.kde.kcalc|blueman-manager|nm-connection-editor|pavucontrol)" },
  float = true,
})

-- Popups de Kitty -> flotantes
hl.window_rule({
  name  = "float-kitty-popup",
  match = { class = "kitty", title = "^(popup)$" },
  float = true,
})

-- Menú de apagado (wlogout): desenfocar el escritorio que queda detrás
hl.layer_rule({
  name  = "blur-wlogout",
  match = { namespace = "logout_dialog" },
  blur  = true,
})

-- Cristal esmerilado detrás de las superficies translúcidas
hl.layer_rule({ name = "blur-waybar", match = { namespace = "waybar" }, blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "blur-rofi",   match = { namespace = "rofi" },   blur = true, ignore_alpha = 0.3 })
hl.layer_rule({ name = "blur-dunst",  match = { namespace = "notifications" }, blur = true, ignore_alpha = 0.3 })
