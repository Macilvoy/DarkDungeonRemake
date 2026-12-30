local random = require("systems.random")
local generator = require("systems.character_generator")
local calculator = require("systems.stat_calculator")

local M = {}

function M.run()
    local rng = random.new(12345)

    local distribution = {}
    local total_conditions = 0
    local sample_size = 10000

    for i = 1, sample_size do
        local character = generator.generate(
            rng,
            "test_" .. i,
            nil,
            "initial"
        )

        local stats = calculator.calculate(character)

        local count =
            #character.negative_quirks +
            #character.injuries +
            #character.afflictions

        distribution[count] =
            (distribution[count] or 0) + 1

        total_conditions = total_conditions + count

        assert(character.id == "test_" .. i)
        assert(character.name ~= nil)
        assert(character.class ~= nil)

        assert(stats.max_health > 0)
        assert(stats.max_mind > 0)

        assert(character.survival.health == stats.max_health)
        assert(character.survival.mind == stats.max_mind)

        assert(#character.negative_quirks <= 3)
        assert(#character.injuries <= 2)
        assert(#character.afflictions <= 2)

        assert(count <= 6)

        for name, value in pairs(stats.attributes) do
            assert(value >= 1, "Invalid attribute: " .. name)
        end
    end

    print("=== CHARACTER GENERATION TEST ===")
    print("Generated characters: " .. sample_size)

    for count = 0, 6 do
        local amount = distribution[count] or 0

        print(string.format(
            "%d conditions: %d characters (%.2f%%)",
            count,
            amount,
            amount / sample_size * 100
        ))
    end

    print(string.format(
        "Average conditions: %.2f",
        total_conditions / sample_size
    ))

    print("ALL CHARACTER TESTS PASSED")
end

return M