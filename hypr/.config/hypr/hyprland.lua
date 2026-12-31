local displays = require("modules.displays")
-- Colores: generados por `theme`; si aún no existe, paleta Nord de respaldo.
local ok, colors = pcall(require, "modules.theme")
if not ok then
  colors = {
    active_border   = { colors = { "rgba(88c0d0ee)", "rgba(81a1c1ee)" }, angle = 45 },
    inactive_border = "rgba(3b4252aa)",
    shadow          = "rgba(272c36ee)",
  }
end
require("modules.binds")
require("modules.rules")

hl.config({
  input = {
    kb_layout = "es",
    touchpad = {
      natural_scroll = true,
    },
  },

  misc = {
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    -- Evita que las apps queden ancladas al workspace donde se lanzaron.
    -- Sin esto, las apps que arrancan durante el inicio (firefox restaurando
    -- sesion) creaban workspaces fantasma fuera de los 5 gestionados, porque
    -- el monitor externo (NVIDIA) se inicializa despues que la pantalla
    -- interna (AMD, boot_vga) y el reparto de workspaces se desplazaba.
    initial_workspace_tracking = 0,
  },

  general =  {
    gaps_in  = 6,
    gaps_out = 16,
    border_size = 2,
    col = {
      active_border   = colors.active_border,
      inactive_border = colors.inactive_border,
    },
    resize_on_border = true,
  },

  decoration = {
    rounding = 14,
    rounding_power = 4,          -- esquinas "squircle", más suaves que un círculo
    active_opacity   = 1.0,
    inactive_opacity = 0.94,

    blur = {
      enabled  = true,
      size     = 8,
      passes   = 3,
      noise    = 0.02,
      contrast = 0.95,
      brightness = 0.9,
      vibrancy = 0.2,
      vibrancy_darkness = 0.3,
      popups   = true,
    },

    shadow = {
      enabled = true,
      range   = 24,
      render_power = 3,
      color   = colors.shadow,
    },
  },

  animations = {
    enabled = true,
  },

  debug = {
    -- Fuerza que scale = 1 se respete (evita que Hyprland salte a 1.5 en 2560x1440).
    disable_scale_checks = true,
  },
})

-- Curvas: easeOutQuint para casi todo, "overshoot" para el rebote al abrir
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 } } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 } } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 } } })
hl.curve("overshoot",      { type = "bezier", points = { { 0.05, 0.9 },  { 0.1, 1.05 } } })

hl.animation({ leaf = "global",        enabled = true, speed = 9,   bezier = "easeOutQuint" })
hl.animation({ leaf = "border",        enabled = true, speed = 8,   bezier = "easeOutQuint" })
hl.animation({ leaf = "borderangle",   enabled = true, speed = 60,  bezier = "linear",       style = "loop" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 6,   bezier = "overshoot",    style = "popin 80%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 5,   bezier = "easeOutQuint", style = "popin 85%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = 5,   bezier = "easeOutQuint" })
hl.animation({ leaf = "fade",          enabled = true, speed = 6,   bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 5,   bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 6,   bezier = "easeOutQuint", style = "slide" })

hl.on("hyprland.start", function()
  hl.exec_cmd("pidof hypridle || hypridle")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd("hyprpaper")
  -- hyprpaper arranca con el fondo fijo de hyprpaper.conf; `theme boot` espera a que
  -- responda y pone el fondo del tema activo.
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/theme boot")

  -- Leer el estado real de la tapa antes de aplicar el perfil, para soportar
  -- arrancar con la tapa ya cerrada y monitor externo conectado (modo dock).
  displays.refresh_lid()
  displays.apply()
  -- Empezar siempre en el workspace 1 (Hyprland reparte los workspaces por
  -- orden de deteccion y el monitor externo recibia el 2).
  displays.focus_first_workspace()

  -- Waybar se lanza mediante un script con lock que garantiza una sola
  -- instancia (hyprland.start y monitor.added pueden dispararse a la vez)
  -- y que espera al IPC de Hyprland (bug upstream waybar #3742).
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/waybar-restart.sh")
end)

hl.on("monitor.added", function()
  displays.apply()
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/waybar-restart.sh")
end)

hl.on("monitor.removed", function()
  displays.apply()
  hl.exec_cmd(os.getenv("HOME") .. "/.local/bin/waybar-restart.sh")
end)

hl.on("config.reloaded", function()
  displays.apply()
end)
