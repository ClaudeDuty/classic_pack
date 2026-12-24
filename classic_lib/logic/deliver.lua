-- Who gets how much. Pure Lua, no engine.
local deliver = {}

--[[ Hands out up to `budget` items, or mB of a fluid.
destinations: list of { distance = }, nearest first
turn: a number that grows by one after each delivery; decides who of those at
      the same distance is served first
give(destination, most): moves up to `most` items there, returns how many
portion: optional; how many at a time go to each of several destinations, 1 if
         left out

Nearer destinations are filled first. Those at the same distance share evenly;
what one cannot take goes to the others. Returns how many items were moved. ]]
function deliver.run(destinations, budget, turn, give, portion)
	local left, first = budget, 1
	while left > 0 and destinations[first] do
		local last = first
		while destinations[last + 1] and destinations[last + 1].distance == destinations[first].distance do
			last = last + 1
		end
		local open, count = {}, last - first + 1
		for i = 0, count - 1 do open[#open + 1] = destinations[first + (turn + i) % count] end

		while left > 0 and #open > 0 do
			local still_open = {}
			for _, destination in ipairs(open) do
				-- Bit by bit, because nobody knows how much there is to share.
				local share = #open == 1 and left or math.min(left, portion or 1)
				local given = share > 0 and give(destination, share) or 0
				left = left - given
				if given > 0 and given == share then still_open[#still_open + 1] = destination end
			end
			open = still_open
		end
		first = last + 1
	end
	return budget - left
end

return deliver
