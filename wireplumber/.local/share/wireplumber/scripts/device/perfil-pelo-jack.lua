-- Perfil da placa do note segue o jack do fone.
--
-- A placa do note (SOF, Meteor Lake, skl_hda_dsp_generic) tem dois perfis HiFi
-- que se excluem: um com "Headphones" e outro com "Speaker". O WirePlumber não
-- troca de perfil quando o fone entra ou sai: fica no perfil salvo, e aí ou o
-- alto-falante some da lista (perfil de fone sem fone) ou o fone não toca
-- (perfil de alto-falante com fone).
--
-- Aqui: fone plugado → perfil com Headphones; senão → perfil com Speaker. Vale
-- antes do perfil salvo, e roda de novo a cada mudança no jack. Escolher outro
-- perfil à mão (pavucontrol) dura até o próximo plug/unplug ou reinício.
-- Em outra máquina o nome da placa não bate e o script não faz nada.

cutils = require ("common-utils")
log = Log.open_topic ("s-device")

local PLACA = "skl_hda_dsp_generic"

local function eh_a_placa (device)
  local nome = device.properties ["device.name"] or ""
  return nome:find (PLACA, 1, true) ~= nil
end

local function fone_plugado (device)
  for p in device:iterate_params ("EnumRoute") do
    local rota = cutils.parseParam (p, "EnumRoute")
    if rota and rota.direction == "Output" and rota.name
        and rota.name:find ("Headphones", 1, true) then
      return rota.available == "yes"
    end
  end
  return false
end

local function perfil_com (device, saida)
  for p in device:iterate_params ("EnumProfile") do
    local perfil = cutils.parseParam (p, "EnumProfile")
    if perfil and perfil.name:find (saida, 1, true) and perfil.available ~= "no" then
      return perfil
    end
  end
  return nil
end

SimpleEventHook {
  name = "device/perfil-pelo-jack",
  before = "device/find-stored-profile",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "select-profile" },
    },
  },
  execute = function (event)
    if event:get_data ("selected-profile") then
      return
    end
    local device = event:get_subject ()
    if not eh_a_placa (device) then
      return
    end
    local saida = fone_plugado (device) and "Headphones" or "Speaker"
    local perfil = perfil_com (device, saida)
    if perfil then
      log:info (device, "perfil-pelo-jack: " .. perfil.name)
      event:set_data ("selected-profile", perfil)
    end
  end
}:register ()

-- Plugar/tirar o fone muda a disponibilidade das rotas (EnumRoute), não a dos
-- perfis, então o select-profile padrão não roda: dispara ele aqui.
SimpleEventHook {
  name = "device/jack-muda-perfil",
  interests = {
    EventInterest {
      Constraint { "event.type", "=", "device-params-changed" },
      Constraint { "event.subject.param-id", "=", "EnumRoute" },
    },
  },
  execute = function (event)
    local device = event:get_subject ()
    if eh_a_placa (device) then
      event:get_source ():call ("push-event", "select-profile", device, nil)
    end
  end
}:register ()
