local M = {}

M.definitions = {
	paranoia = {
		name = "Paranoia",
		description = "Constantly suspects danger.",
		weight = 10,
		modifiers = {
			stress_gain_multiplier = 1.25,
			fear_resistance = -10
		}
	},

	hopelessness = {
		name = "Hopelessness",
		description = "Has lost confidence in survival.",
		weight = 8,
		modifiers = {
			willpower = -3,
			attack_multiplier = 0.90
		}
	},

	irrationality = {
		name = "Irrationality",
		description = "Struggles to make rational decisions.",
		weight = 8,
		modifiers = {
			intelligence = -2,
			accuracy = -5
		}
	},

	masochism = {
		name = "Masochism",
		description = "Develops an unhealthy relationship with pain.",
		weight = 5,
		modifiers = {
			defense_multiplier = 0.85
		}
	}
}

return M