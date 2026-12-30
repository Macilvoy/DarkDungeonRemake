local M = {}

M.definitions = {
	initial = {
		condition_counts = {
			{ count = 0, weight = 1 },
			{ count = 1, weight = 9 },
			{ count = 2, weight = 40 },
			{ count = 3, weight = 150 },
			{ count = 4, weight = 350 },
			{ count = 5, weight = 300 },
			{ count = 6, weight = 150 }
		},

		categories = {
			{ id = "negative_quirks", weight = 50, max = 3 },
			{ id = "injuries", weight = 30, max = 2 },
			{ id = "afflictions", weight = 20, max = 2 }
		}
	}
}

return M