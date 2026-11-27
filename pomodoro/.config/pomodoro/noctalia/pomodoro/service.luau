--!nonstrict
-- Lê `pomodoro status --json` a cada segundo e publica em noctalia.state ("estado").

local pomodoro = require("./pomodoro.luau")

noctalia.setUpdateInterval(1000)

local ocupado = false
local ultimo = nil

local function ler()
  if ocupado then
    return
  end
  ocupado = noctalia.runAsync({ pomodoro.bin, "status", "--json" }, function(r)
    ocupado = false
    local t = { ativo = false }
    if r.exitCode == 0 and r.stdout and r.stdout ~= "" then
      local ok, dec = pcall(noctalia.json.decode, r.stdout)
      if ok and type(dec) == "table" then
        t = dec
      end
    end
    local chave = noctalia.json.encode(t)
    if chave ~= ultimo then
      ultimo = chave
      noctalia.state.set("estado", t)
    end
  end)
end

function update()
  ler()
end

ler()
