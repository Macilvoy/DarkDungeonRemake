local M = {}

function M.new(seed)
	local state = math.floor(seed) % 2147483647

	if state <= 0 then
		state = state + 2147483646
	end

	local rng = {}

	function rng.next()
		state = (state * 16807) % 2147483647
		return (state - 1) / 2147483646
	end

	function rng.integer(min, max)
		return min + math.floor(rng.next() * (max - min + 1))
	end

	function rng.chance(probability)
		return rng.next() < probability
	end

	function rng.choice(list)
		return list[rng.integer(1, #list)]
	end

	function rng.get_state()
		return state
	end

	return rng
end

return M