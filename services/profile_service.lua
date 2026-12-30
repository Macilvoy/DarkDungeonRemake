local random = require("systems.random")
local generator = require("systems.character_generator")

local M = {}

local SAVE_VERSION = 1

function M.create()
    local seed = os.time()
    local rng = random.new(seed)

    local profile = {
        version = SAVE_VERSION,

        created_at = os.time(),

        seed = seed,
        rng_state = seed,

        next_character_id = 1,

        initial_selection_completed = false,
        initial_candidates = {},

        company = {
            name = "",
            gold = 0,
            roster = {},
            inventory = {},
            memorial = {},
            buildings = {}
        },

        statistics = {
            expeditions_started = 0,
            expeditions_completed = 0,
            characters_lost = 0,
            enemies_killed = 0
        }
    }

    for i = 1, 3 do
        local id = "character_" .. profile.next_character_id

        profile.next_character_id =
            profile.next_character_id + 1

        local character = generator.generate(
            rng,
            id,
            nil,
            "initial"
        )

        profile.initial_candidates[i] = character
    end

    profile.rng_state = rng.get_state()

    return profile
end

return M