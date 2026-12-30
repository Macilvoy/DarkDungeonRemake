local classes = require("data.classes")
local quirks = require("data.quirks")
local injuries = require("data.injuries")
local afflictions = require("data.afflictions")
local names = require("data.names")
local profiles = require("data.generation_profiles")
local stat_calculator = require("systems.stat_calculator")

local M = {}

local attribute_order = {
	"strength",
	"agility",
	"endurance",
	"intelligence",
	"willpower",
	"perception",
	"luck"
}

local function copy_list(source)
	local result = {}

	for i, value in ipairs(source) do
		result[i] = value
	end

	return result
end

local function weighted_choice(definitions, rng, excluded)
	local keys = {}
	local total_weight = 0

	for id, definition in pairs(definitions) do
		if not excluded[id] then
			keys[#keys + 1] = id
			total_weight = total_weight + definition.weight
		end
	end

	if total_weight <= 0 then
		return nil
	end

	table.sort(keys)

	local roll = rng.integer(1, total_weight)

	for _, id in ipairs(keys) do
		roll = roll - definitions[id].weight

		if roll <= 0 then
			return id
		end
	end
end

local function weighted_entry(entries, rng)
    local total = 0

    for _, entry in ipairs(entries) do
        total = total + entry.weight
    end

    if total <= 0 then
        return nil
    end

    local roll = rng.integer(1, total)

    for _, entry in ipairs(entries) do
        roll = roll - entry.weight

        if roll <= 0 then
            return entry
        end
    end
end

local function generate_conditions(profile, rng)
    local databases = {
        negative_quirks = quirks.definitions,
        injuries = injuries.definitions,
        afflictions = afflictions.definitions
    }

    local result = {
        negative_quirks = {},
        injuries = {},
        afflictions = {}
    }

    local excluded = {
        negative_quirks = {},
        injuries = {},
        afflictions = {}
    }

    local count = weighted_entry(
        profile.condition_counts,
        rng
    ).count

    for i = 1, count do
        local available = {}

        for _, category in ipairs(profile.categories) do
            local id = category.id
            local has_unused = false

            for condition_id, definition in pairs(databases[id]) do
                if not excluded[id][condition_id]
                    and definition.weight > 0 then
                    has_unused = true
                    break
                end
            end

            if #result[id] < category.max and has_unused then
                available[#available + 1] = category
            end
        end

        local category = weighted_entry(available, rng)

        if not category then
            break
        end

        local id = category.id

        local condition = weighted_choice(
            databases[id],
            rng,
            excluded[id]
        )

        if condition then
            result[id][#result[id] + 1] = condition
            excluded[id][condition] = true
        end
    end

    return result
end

function M.generate(rng, character_id, class_id, profile_id)
    profile_id = profile_id or "initial"

    local profile = assert(
        profiles.definitions[profile_id],
        "Unknown generation profile"
    )

    local conditions = generate_conditions(profile, rng)
	class_id = class_id or rng.choice(classes.order)

	local class = assert(
		classes.definitions[class_id],
		"Unknown character class"
	)

	local attributes = {}

	for _, name in ipairs(attribute_order) do
		local range = class.attributes[name]

		attributes[name] = rng.integer(
			range.min,
			range.max
		)
	end

	local character = {
		id = character_id,
		name = rng.choice(names.names),
		class = class_id,

		level = 1,
		experience = 0,
		alive = true,

		attributes = attributes,

		survival = {
			health = 0,
			mind = 0,
			hunger = 0,
			stress = 0
		},

		body_parts = {
			head = { health = 100, missing = false },
			torso = { health = 100, missing = false },
			left_arm = { health = 100, missing = false },
			right_arm = { health = 100, missing = false },
			left_leg = { health = 100, missing = false },
			right_leg = { health = 100, missing = false }
		},

		positive_quirks = {},

		negative_quirks = conditions.negative_quirks,

		injuries = conditions.injuries,

		afflictions = conditions.afflictions,

		skills = copy_list(class.skills),

		equipment = {},
		inventory = {}
	}

	local stats = stat_calculator.calculate(character)

	character.survival.health = stats.max_health
	character.survival.mind = stats.max_mind
	
	return character
end

return M