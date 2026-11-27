--!nonstrict
-- Ponte com o binário `pomodoro`: formatar tempo e mandar comandos.

local M = {}

M.bin = "/home/rud/.local/bin/pomodoro"

function M.tempo(seg)
  seg = math.max(0, math.floor(seg or 0))
  return string.format("%02d:%02d", seg // 60, seg % 60)
end

-- Manda um subcomando (pausa, pula, para, bg) e pede uma leitura nova do estado.
function M.cmd(sub, depois)
  noctalia.runAsync({ M.bin, sub }, function(_)
    if depois then
      depois()
    end
  end)
end

return M
