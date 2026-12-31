-- Gestion de monitores / perfiles de pantalla
--
-- Comportamiento deseado:
--   * Monitor externo conectado + tapa abierta -> escritorio extendido: portatil
--     abajo (workspaces 1-3) y externo encima (workspaces 4-6).
--   * Tapa cerrada (con externo conectado)     -> solo el externo, portatil apagado.
--   * Tapa abierta de nuevo                     -> vuelve al modo extendido.
--   * Externo desconectado                      -> todo en el portatil a su modo nativo.
--
-- IMPORTANTE: los nombres de conector pueden cambiar (eDP-1 -> eDP-2, DP-6 -> DP-1)
-- segun el orden de carga de los drivers. Por eso NO se usan nombres fijos:
-- el portatil se detecta por el prefijo "eDP" y el externo es cualquier otro.

local M = {}

-- Lee el estado real de la tapa desde ACPI (legible sin root).
-- Devuelve true si esta cerrada, false si esta abierta o no se puede leer.
local function lid_is_closed()
  local paths = {
    "/proc/acpi/button/lid/LID0/state",
    "/proc/acpi/button/lid/LID/state",
  }
  for _, path in ipairs(paths) do
    local f = io.open(path, "r")
    if f then
      local content = f:read("*a") or ""
      f:close()
      if content:match("closed") then
        return true
      end
      return false
    end
  end
  return false
end

-- Estado de la tapa del portatil. Se inicializa con el estado REAL (para que
-- arrancar con la tapa ya cerrada aplique el perfil correcto) y luego lo
-- mantienen actualizado los binds del Lid Switch.
M.lid_closed = lid_is_closed()

-- Devuelve el nombre del monitor interno (eDP*) o nil si no esta presente.
local function find_laptop()
  for _, mon in ipairs(hl.get_monitors()) do
    if mon.name and mon.name:match("^eDP") then
      return mon.name
    end
  end
  return nil
end

-- Devuelve el nombre del primer monitor externo (no eDP) o nil.
local function find_external()
  for _, mon in ipairs(hl.get_monitors()) do
    if mon.name and not mon.name:match("^eDP") then
      return mon.name
    end
  end
  return nil
end

-- Vuelve a leer el estado real de la tapa (util al arrancar, cuando los binds
-- del Lid Switch aun no han disparado ningun evento).
function M.refresh_lid()
  M.lid_closed = lid_is_closed()
end

-- Numero de workspaces por pantalla (coincide con los binds SUPER+1..6 y con
-- persistent-workspaces de waybar).
local WORKSPACE_COUNT = 3

-- Ancla los workspaces al monitor indicado y los hace persistentes.
--
-- Motivo: Hyprland reparte los workspaces por ORDEN DE DETECCION de monitores.
-- La pantalla interna (GPU AMD, boot_vga) se inicializa antes que el externo
-- (GPU NVIDIA), asi que el externo recibia el workspace 2 en vez del 1.
-- Anclandolos explicitamente al monitor activo se evita ese reparto arbitrario.
local function assign_workspaces(monitor, first, last)
  if not monitor then
    return
  end
  for i = first, last do
    hl.workspace_rule({
      workspace  = tostring(i),
      monitor    = monitor,
      persistent = true,
      default    = (i == first),
    })
  end
end

-- Vacia los workspaces que no son 1..6 y saca de ellos a los monitores.
--
-- Motivo: al conectar el externo, los 6 workspaces ya existen en el portatil, asi
-- que Hyprland le crea el primero libre (el 7) ANTES de que apply() le asigne 4-6.
-- Las reglas mueven 4-6 al externo, pero el monitor sigue mostrando el 7, que no
-- tiene atajo ni sale en waybar. Un workspace vacio y no visible desaparece solo.
local function sweep_stray_workspaces()
  local last     = WORKSPACE_COUNT * 2
  local laptop   = find_laptop()
  local extended = laptop and find_external() and not M.lid_closed

  -- Primer workspace que le corresponde a un monitor.
  local function home_of(monitor)
    if extended and monitor and monitor.name ~= laptop then
      return WORKSPACE_COUNT + 1
    end
    return 1
  end

  for _, ws in ipairs(hl.get_workspaces()) do
    if not ws.special and ws.id and ws.id > last then
      local target = home_of(ws.monitor)
      for _, win in ipairs(hl.get_workspace_windows(ws)) do
        hl.dispatch(hl.dsp.window.move({
          workspace = target,
          window    = "address:" .. win.address,
          follow    = false,
        }))
      end
    end
  end

  local focused = hl.get_active_workspace()
  local back    = focused and focused.id
  local moved   = false
  for _, mon in ipairs(hl.get_monitors()) do
    local ws = mon.active_workspace
    if ws and ws.id and ws.id > last then
      local target = home_of(mon)
      if ws.id == back then
        back = target
      end
      hl.dispatch(hl.dsp.focus({ workspace = target }))
      moved = true
    end
  end
  -- Devolver el foco al workspace en el que estaba el usuario.
  if moved and back then
    hl.dispatch(hl.dsp.focus({ workspace = back }))
  end
end

-- Aplica el perfil de pantalla segun los monitores presentes y el estado de la tapa.
function M.apply()
  local laptop   = find_laptop()
  local external = find_external()

  local extended = external and laptop and not M.lid_closed

  if extended then
    -- Tapa abierta + externo: escritorio extendido. Portatil abajo
    -- (origen) y el externo encima.
    hl.monitor({
      output   = laptop,
      mode     = "preferred",
      position = "0x0",
      scale    = 1,
    })
    hl.monitor({
      output   = external,
      mode     = "preferred",
      position = "auto-up",
      scale    = 1,
    })
  elseif external then
    -- Tapa cerrada (o sin portatil): solo el externo.
    hl.monitor({
      output   = external,
      mode     = "preferred",
      position = "0x0",
      scale    = 1,
    })
    if laptop then
      hl.monitor({ output = laptop, disabled = true })
    end
  elseif laptop then
    -- Sin externo: todo en el portatil, modo nativo, sin mirror.
    hl.monitor({
      output   = laptop,
      mode     = "preferred",
      position = "0x0",
      scale    = 1,
    })
  end

  -- Anclar los workspaces: en modo extendido 1-3 al portatil y 4-6 al externo;
  -- en cualquier otro caso, los 6 al unico monitor activo.
  if extended then
    assign_workspaces(laptop, 1, WORKSPACE_COUNT)
    assign_workspaces(external, WORKSPACE_COUNT + 1, WORKSPACE_COUNT * 2)
  else
    assign_workspaces(external or laptop, 1, WORKSPACE_COUNT * 2)
  end

  -- Con retardo: durante la reconfiguracion de monitores Hyprland ignora los
  -- cambios de workspace.
  hl.timer(sweep_stray_workspaces, { timeout = 500, type = "oneshot" })
end

-- Enfoca el workspace 1. Se llama al arrancar (no dentro de apply()) porque
-- durante la reconfiguracion de monitores el cambio de workspace se ignora.
function M.focus_first_workspace()
  hl.dispatch(hl.dsp.focus({ workspace = 1 }))
end

return M
