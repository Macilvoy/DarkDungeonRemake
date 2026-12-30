local M = {}

M.definitions = {
	damaged_knee = {
		name = "Damaged Knee",
		description = "An old injury that limits mobility.",
		weight = 10,
		body_part = "left_leg",
		treatable = true,
		modifiers = {
			speed = -2,
			dodge = -5
		}
	},

	fractured_arm = {
		name = "Fractured Arm",
		description = "A fracture that weakens physical attacks.",
		weight = 5,
		body_part = "right_arm",
		treatable = true,
		modifiers = {
			attack_multiplier = 0.80
		}
	},

	damaged_eye = {
		name = "Damaged Eye",
		description = "Impaired vision reduces combat accuracy.",
		weight = 5,
		body_part = "head",
		treatable = false,
		modifiers = {
			accuracy = -10,
			perception = -2
		}
	},

	damaged_ribs = {
		name = "Damaged Ribs",
		description = "Painful breathing limits endurance.",
		weight = 8,
		body_part = "torso",
		treatable = true,
		modifiers = {
			max_health_multiplier = 0.90
		}
	}
}

return M