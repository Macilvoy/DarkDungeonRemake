local M = {}

M.definitions = {
	knight = {
		name = "Knight",
		description = "A resilient warrior clad in heavy armor.",

		attributes = {
			strength     = { min = 8, max = 14 },
			agility      = { min = 3, max = 8 },
			endurance    = { min = 10, max = 16 },
			intelligence = { min = 2, max = 7 },
			willpower    = { min = 5, max = 12 },
			perception   = { min = 4, max = 10 },
			luck         = { min = 1, max = 10 }
		},

		skills = {
			"slash",
			"guard"
		}
	},

	rogue = {
		name = "Rogue",
		description = "A swift and deadly opportunist.",

		attributes = {
			strength     = { min = 4, max = 10 },
			agility      = { min = 10, max = 16 },
			endurance    = { min = 4, max = 10 },
			intelligence = { min = 4, max = 10 },
			willpower    = { min = 3, max = 9 },
			perception   = { min = 8, max = 14 },
			luck         = { min = 4, max = 12 }
		},

		skills = {
			"stab",
			"evade"
		}
	},

	mage = {
		name = "Mage",
		description = "A wielder of forbidden arcane powers.",

		attributes = {
			strength     = { min = 2, max = 6 },
			agility      = { min = 4, max = 9 },
			endurance    = { min = 3, max = 8 },
			intelligence = { min = 10, max = 16 },
			willpower    = { min = 8, max = 14 },
			perception   = { min = 5, max = 11 },
			luck         = { min = 1, max = 10 }
		},

		skills = {
			"arcane_bolt",
			"meditate"
		}
	}
}

M.order = {
	"knight",
	"rogue",
	"mage"
}

return M