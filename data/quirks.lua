local M = {}

M.positive_definitions = { resolute={name="Resolute",modifiers={stress_gain_multiplier=.85,fear_resistance=5}} }

M.definitions = {
	claustrophobic = {
		name = "Claustrophobic",
		description = "Fears narrow and enclosed spaces.",
		weight = 10,
		modifiers = {
			narrow_passage_stress_multiplier = 1.25
		}
	},

	cowardly = {
		name = "Cowardly",
		description = "Easily frightened by dangerous enemies.",
		weight = 10,
		modifiers = {
			fear_resistance = -10
		}
	},

	clumsy = {
		name = "Clumsy",
		description = "Struggles with precise movements.",
		weight = 10,
		modifiers = {
			accuracy = -5,
			dodge = -3
		}
	},

	frail = {
		name = "Frail",
		description = "Physically vulnerable to injury.",
		weight = 8,
		modifiers = {
			max_health_multiplier = 0.85
		}
	},

	nervous = {
		name = "Nervous",
		description = "Accumulates stress more quickly.",
		weight = 10,
		modifiers = {
			stress_gain_multiplier = 1.20
		}
	}
}

return M