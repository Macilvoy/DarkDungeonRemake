local M = {}

M.definitions = {
 bleeding={name="Bleeding",description="Loses health during expedition actions.",weight=0,treatable=true,modifiers={}},
 poisoned={name="Poisoned",description="Loses health and mind during expedition actions.",weight=0,treatable=true,modifiers={}},
 infection={name="Infection",description="Reduces endurance and maximum health.",weight=0,treatable=true,modifiers={endurance=-2,max_health_multiplier=.9}},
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