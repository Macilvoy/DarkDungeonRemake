local quirks = require("data.quirks")
local injuries = require("data.injuries")
local afflictions = require("data.afflictions")

local items=require("data.items")
local M = {}

local function clamp(value, minimum, maximum)
    return math.max(minimum, math.min(maximum, value))
end

local function copy_table(source)
    local result = {}

    for key, value in pairs(source) do
        result[key] = value
    end

    return result
end

local function collect_modifiers(character)
    local additive = {}
    local multiplicative = {}

    local function collect(modifiers)
        for key, value in pairs(modifiers or {}) do
            local stat = key:match("^(.-)_multiplier$")

            if stat then
                multiplicative[stat] =
                    (multiplicative[stat] or 1) * value
            else
                additive[key] =
                    (additive[key] or 0) + value
            end
        end
    end

    local function collect_conditions(ids, definitions)
        for _, id in ipairs(ids or {}) do
            local definition = definitions[id]

            if definition then
                collect(definition.modifiers)
            end
        end
    end

    collect_conditions(character.positive_quirks, quirks.positive_definitions or {})
    collect_conditions(
        character.negative_quirks,
        quirks.definitions
    )

    collect_conditions(
        character.injuries,
        injuries.definitions
    )

    collect_conditions(
        character.afflictions,
        afflictions.definitions
    )

    for part,limb in pairs(character.body_parts or {}) do
        if limb.missing then
            if part=="left_arm" or part=="right_arm" then collect({attack_multiplier=.65,magic_attack_multiplier=.85}) end
            if part=="left_leg" or part=="right_leg" then collect({speed_multiplier=.6,dodge_multiplier=.6}) end
        end
    end
    for slot,id in pairs(character.equipment or {}) do
        if items[id] then
            local instance=(character.equipment_instances or {})[slot]
            local modifiers=instance and instance.modifiers or items[id].modifiers
            collect(modifiers)
            local level=(character.equipment_upgrades or {})[slot] or 0
            local bonus={}
            for k,v in pairs(modifiers or {}) do if v>0 then bonus[k]=v*level*0.25 end end
            collect(bonus)
        end
    end
    return additive, multiplicative
end

function M.calculate(character)
    local additive, multiplicative =
        collect_modifiers(character)

    local function modified(name, value)
        return (value + (additive[name] or 0))
            * (multiplicative[name] or 1)
    end

    local attributes = copy_table(character.attributes)

    for name, value in pairs(attributes) do
        attributes[name] = math.max(
            1,
            math.floor(modified(name, value))
        )
    end

    local a = attributes

    local stats = {
        max_health = 10 + a.endurance * 3,
        max_mind = 40 + a.willpower * 5,

        attack = a.strength * 2,
        magic_attack = a.intelligence * 2,

        defense = a.endurance,
        magic_defense = a.willpower,

        accuracy = 60 + a.perception * 2,
        dodge = a.agility * 2,
        critical_chance = a.luck,

        speed = a.agility,
        protection = 0,

        bleed_resistance = a.endurance * 2,
        poison_resistance = a.endurance * 2,
        disease_resistance = a.endurance * 2,
        stun_resistance = a.endurance * 2,

        debuff_resistance = a.willpower * 2,
        fear_resistance = a.willpower * 3,
        death_resistance = 30 + a.willpower * 2,

        stress_gain = 1,
        narrow_passage_stress = 1
    }

    for name, value in pairs(stats) do
        stats[name] = modified(name, value)
    end

    -- Hunger penalties apply to final combat stats, including equipment bonuses.
    local hunger=clamp((character.survival or {}).hunger or 0,0,100)
    local tier=math.floor(hunger/20)+1
    local power=({1,.90,.75,.60,.40,.25})[tier]
    local precision=({1,.90,.80,.65,.50,.35})[tier]
    local speed=({1,.95,.85,.70,.55,.40})[tier]
    stats.attack=stats.attack*power
    stats.magic_attack=stats.magic_attack*power
    stats.accuracy=stats.accuracy*precision
    stats.dodge=stats.dodge*precision
    stats.speed=stats.speed*speed

    local mind=clamp((character.survival or {}).mind or stats.max_mind,0,stats.max_mind)
    local ratio=mind/math.max(1,stats.max_mind)
    local mental=ratio==0 and 5 or ratio<=.25 and 4 or ratio<=.5 and 3 or ratio<=.75 and 2 or 1
    stats.stress_gain=stats.stress_gain*({1,1.25,1.5,2,2.5})[mental]
    stats.accuracy=stats.accuracy*({1,1,.85,.70,.45})[mental]
    if mental==5 then stats.attack=stats.attack*.5;stats.magic_attack=stats.magic_attack*.5 end
    stats.max_stamina=math.max(15,math.floor((30+a.endurance*3)*power))
    stats.stamina_recovery=math.max(1,math.floor((1+a.endurance*.12)*precision))
    stats.stamina_efficiency=math.min(35,a.agility)
    if (character.equipment or {}).armor=="chainmail" then stats.stamina_efficiency=math.max(0,stats.stamina_efficiency-10) end
    local percentage_stats = {
        "accuracy",
        "dodge",
        "critical_chance",
        "protection",
        "bleed_resistance",
        "poison_resistance",
        "disease_resistance",
        "stun_resistance",
        "debuff_resistance",
        "fear_resistance",
        "death_resistance"
    }

    for _, name in ipairs(percentage_stats) do
        stats[name] = clamp(stats[name], 0, 100)
    end

    for name, value in pairs(stats) do
        if name ~= "stress_gain"
            and name ~= "narrow_passage_stress" then

            stats[name] = math.max(0, math.floor(value))
        end
    end

    stats.max_health = math.max(1, stats.max_health)
    stats.max_mind = math.max(1, stats.max_mind)

    stats.attributes = attributes

    return stats
end

return M