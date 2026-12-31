local M = {}
local equipment = require("systems.equipment_instances")

local APPLICATION_ID = "dark_dungeons"
local SAVE_NAME = "profile"

local function get_path()
    return sys.get_save_file(
        APPLICATION_ID,
        SAVE_NAME
    )
end

function M.save(profile)
    local success, result = pcall(
        sys.save,
        get_path(),
        profile
    )

    if not success then
        return false, tostring(result)
    end

    if not result then
        return false, "Save operation failed"
    end

    return true
end

function M.load()
    local success, result = pcall(
        sys.load,
        get_path()
    )

    if not success then
        return nil, tostring(result)
    end

    if type(result) ~= "table" then
        return nil, "Invalid save data"
    end

    if next(result) == nil then
        return nil, "not_found"
    end

    if result.version ~= 1 then
        return nil, "Unsupported save version"
    end

    if type(result.company) ~= "table" or type(result.company.roster) ~= "table" or type(result.rng_state) ~= "number" then
        return nil, "Invalid profile structure"
    end
    equipment.ensure(result)
    return result
end

return M