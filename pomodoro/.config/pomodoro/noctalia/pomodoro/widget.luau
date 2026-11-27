--!nonstrict
-- Barra: ícone + mm:ss. Clique pausa/continua (ou inicia, se não há sessão).

local pomodoro = require("./pomodoro.luau")

local function render()
  local e = noctalia.state.get("estado")
  if not e or not e.ativo then
    barWidget.setGlyph("clock")
    barWidget.setText("")
    barWidget.setTooltip("Pomodoro parado. Clique pra iniciar (25/5).")
    return
  end
  barWidget.setGlyph(e.pausado and "player-pause" or (e.fase_n == 0 and "flame" or "coffee"))
  barWidget.setText(pomodoro.tempo(e.restante))
  local rows = { { key = e.fase, value = pomodoro.tempo(e.restante) .. (e.pausado and " (pausado)" or "") } }
  if e.meta and e.meta ~= "" then
    table.insert(rows, { key = "Meta", value = e.meta })
  end
  if e.tarefa and e.tarefa ~= "" then
    table.insert(rows, { key = "Tarefa", value = e.tarefa })
  end
  barWidget.setTooltip(rows)
end

noctalia.state.watch("estado", function(_)
  render()
end)

function onClick()
  local e = noctalia.state.get("estado")
  pomodoro.cmd((e and e.ativo) and "pausa" or "bg")
end

function onRightClick()
  local e = noctalia.state.get("estado")
  if e and e.ativo then
    pomodoro.cmd("pula")
  end
end

render()
