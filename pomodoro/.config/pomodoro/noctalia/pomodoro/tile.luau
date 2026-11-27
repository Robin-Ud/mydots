--!nonstrict
-- Tile da área de trabalho: fase, relógio grande, barra de progresso e botões.

local pomodoro = require("./pomodoro.luau")

local function render()
  local e = noctalia.state.get("estado")
  local filhos = {}
  if not e or not e.ativo then
    table.insert(filhos, ui.label({ text = "POMODORO", fontSize = 13, color = "on_surface_variant" }))
    table.insert(filhos, ui.label({ text = "parado", fontSize = 40, fontWeight = "bold", color = "on_surface" }))
    table.insert(filhos, ui.button({ text = "Iniciar 25/5", glyph = "player-play", variant = "primary", onClick = "iniciar" }))
  else
    local frac = (e.total and e.total > 0) and (1 - e.restante / e.total) or 0
    local cor = e.fase_n == 0 and "primary" or "tertiary"
    table.insert(filhos, ui.label({ text = e.fase .. (e.pausado and " · pausado" or ""), fontSize = 13, color = cor }))
    table.insert(filhos, ui.label({ text = pomodoro.tempo(e.restante), fontSize = 56, fontWeight = "bold", color = "on_surface" }))
    table.insert(filhos, ui.progress({ progress = frac, fill = cor, width = 220, height = 6 }))
    local linha = e.meta or ""
    if e.tarefa and e.tarefa ~= "" then
      linha = (linha ~= "" and (linha .. " · ") or "") .. e.tarefa
    end
    if linha ~= "" then
      table.insert(filhos, ui.label({ text = linha, fontSize = 12, color = "on_surface_variant", maxWidth = 220 }))
    end
    table.insert(filhos, ui.row({ gap = 6 }, {
      ui.button({ glyph = e.pausado and "player-play" or "player-pause", variant = "secondary", onClick = "pausar" }),
      ui.button({ glyph = "player-skip-forward", variant = "secondary", onClick = "pular" }),
      ui.button({ glyph = "player-stop", variant = "ghost", onClick = "parar" }),
    }))
  end
  desktopWidget.render(ui.column({ gap = 8, padding = 14, align = "center", fill = "surface", radius = 16 }, filhos))
end

function iniciar() pomodoro.cmd("bg") end
function pausar() pomodoro.cmd("pausa") end
function pular() pomodoro.cmd("pula") end
function parar() pomodoro.cmd("para") end

noctalia.state.watch("estado", function(_)
  render()
end)

render()
