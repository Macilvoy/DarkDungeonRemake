-- Presentation only: room state remains owned by expedition_service.
local M = {}
M.width = 1000
M.height = 1110
M.x = 540
M.y = 1050
M.step_duration = 0.32
function M.frame(expedition)
    if expedition.state == "combat" then return "crypt_combat" end
    return ((expedition.room or 0) % 2 == 0) and "crypt_corridor_01" or "crypt_corridor_02"
end
return M
