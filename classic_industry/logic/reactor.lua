-- The core of the Nuclear Reactor, without the engine.
-- `rules` is balance.reactor everywhere.
--
-- The core is a grid of slots, counted along the rows. A state has, for each slot,
--   grid   the piece in it: U, C, I, K or "." for none
--   heat   its temperature
--   left   seconds of a Uranium Cell, or heat a cooler can still take
--   want   the piece it had last, which tubes may put in again
--   kept   for I and K: what was left when one was taken out early
-- and on, paused, lock, tripped (the lock switched it off), time, last (hottest a
-- second ago) and chart (hottest cell over time, the newest at the end).
local reactor = {}

function reactor.new(rules)
	local state = {
		grid = {}, heat = {}, left = {}, want = {}, kept = { I = {}, K = {} }, chart = {},
		on = false, paused = false, lock = true, tripped = false, time = 0, last = 0,
	}
	for i = 1, rules.columns * rules.rows do
		state.grid[i], state.want[i], state.heat[i], state.left[i] = ".", ".", 0, 0
	end
	return state
end

-- How much there is in a piece that was never used.
function reactor.fresh(piece, rules)
	if piece == "U" then return rules.fuel end
	return rules.coolers[piece] and rules.coolers[piece].holds or 0
end

-- Puts a piece in, or takes one out if it is ".". Without this, a slot would have
-- new ice whenever someone takes the old one out and puts it back.
function reactor.put(state, slot, piece, rules, left)
	local kept, before = state.kept, state.grid[slot]
	if kept[before] then kept[before][slot] = state.left[slot] end
	state.grid[slot], state.want[slot] = piece, piece
	state.left[slot] = left or kept[piece] and kept[piece][slot] or reactor.fresh(piece, rules)
end

-- Follows what really lies in the slots. left: seconds of the Uranium Cells.
function reactor.sync(state, pieces, left, rules)
	for i, piece in ipairs(pieces) do
		if state.grid[i] ~= piece then reactor.put(state, i, piece, rules, piece == "U" and left[i] or nil) end
	end
end

-- Seconds left in a Uranium Cell as the wear of the item, and back.
function reactor.wear(left, rules)
	return math.min(65535, math.ceil((rules.fuel - left) / rules.fuel * 65535))
end

function reactor.left_of(wear, rules)
	return math.max(1, rules.fuel - math.floor(wear / 65535 * rules.fuel))
end

local cache = {} -- columns -> rows -> slot -> slots beside it
local function near(rules)
	local columns, rows = rules.columns, rules.rows
	cache[columns] = cache[columns] or {}
	if not cache[columns][rows] then
		local all = {}
		for i = 1, columns * rows do
			local x, beside = (i - 1) % columns, {}
			if x > 0 then beside[#beside + 1] = i - 1 end
			if x < columns - 1 then beside[#beside + 1] = i + 1 end
			if i > columns then beside[#beside + 1] = i - columns end
			if i <= columns * (rows - 1) then beside[#beside + 1] = i + columns end
			all[i] = beside
		end
		cache[columns][rows] = all
	end
	return cache[columns][rows]
end

local function cells_beside(state, beside)
	local count = 0
	for _, j in ipairs(beside) do
		if state.grid[j] == "U" then count = count + 1 end
	end
	return count
end

function reactor.cells(state)
	local count = 0
	for _, piece in ipairs(state.grid) do
		if piece == "U" then count = count + 1 end
	end
	return count
end

-- The heat that counts for everything: that of the hottest Uranium Cell.
function reactor.hottest(state)
	local hottest = 0
	for i, piece in ipairs(state.grid) do
		if piece == "U" then hottest = math.max(hottest, state.heat[i]) end
	end
	return hottest
end

function reactor.in_green(heat, rules)
	return heat >= rules.low and heat < rules.high
end

local function burns(state) return state.on and not state.paused end

-- EU per tick right now.
function reactor.output(state, rules)
	if not burns(state) then return 0 end
	local eu = 0
	for i, beside in ipairs(near(rules)) do
		if state.grid[i] == "U" then eu = eu + rules.power * (1 + cells_beside(state, beside)) end
	end
	return eu * (reactor.in_green(reactor.hottest(state), rules) and rules.bonus or 1)
end

-- Heat of all slots after half a second, which is short enough to stay steady.
local function spread(state, around, rules)
	local grid, heat, change = state.grid, state.heat, {}
	local all = near(rules)
	for i = 1, #grid do change[i] = 0 end
	for i, piece in ipairs(grid) do
		if piece == "U" and burns(state) then
			local beside = cells_beside(state, all[i])
			change[i] = change[i] + rules.heat * (1 + beside) * (2 + beside)
		end
		for _, j in ipairs(all[i]) do
			if j > i then
				local flow = math.min(rules.conduct[piece], rules.conduct[grid[j]]) * (heat[i] - heat[j]) / 2
				change[i], change[j] = change[i] - flow, change[j] + flow
			end
		end
		change[i] = change[i] - (4 - #all[i]) * heat[i] * (rules.wall + rules.water * around.water)
		local cooler = rules.coolers[piece]
		if cooler then
			local taken = math.min(heat[i] * cooler.take, cooler.most)
			change[i] = change[i] - taken
			local lasts = piece == "I" and 1 + rules.copper_saves * around.coppers or 1
			state.left[i] = state.left[i] - taken / 2 / lasts
		end
	end
	for i = 1, #grid do heat[i] = math.max(0, heat[i] + change[i] / 2) end
end

--[[ One second. around: water, blocks of it in the 3x3x3 cube; coppers, blocks of
copper that save ice. Returns what happened, in order, as a list of { kind = }:
  used_up    slot, piece; the slot is empty now
  radiation  the heat has just reached that point
  locked     the safety lock switched it off
  melted     too late; the caller decides what that does ]]
function reactor.step(state, around, rules)
	local events = {}
	state.time = state.time + 1
	spread(state, around, rules)
	spread(state, around, rules)

	for i, piece in ipairs(state.grid) do
		if piece == "U" and burns(state) then state.left[i] = state.left[i] - 1 end
		if (piece == "U" or rules.coolers[piece]) and state.left[i] <= 0 then
			state.grid[i], state.left[i] = ".", 0
			if state.kept[piece] then state.kept[piece][i] = nil end
			events[#events + 1] = { kind = "used_up", slot = i, piece = piece }
		end
	end

	local heat, before = reactor.hottest(state), state.last
	state.last = heat
	if heat >= rules.radiation and before < rules.radiation then events[#events + 1] = { kind = "radiation" } end
	if heat >= rules.melt then
		state.on = false
		events[#events + 1] = { kind = "melted" }
	elseif burns(state) and state.lock and heat >= rules.high then
		state.on, state.tripped = false, true
		events[#events + 1] = { kind = "locked" }
	end

	if state.time % rules.chart.every == 0 then
		state.chart[#state.chart + 1] = math.floor(heat + 0.5)
		if #state.chart > rules.chart.points then table.remove(state.chart, 1) end
	end
	return events
end

--[[ Looks at the cube around the reactor. at(x, y, z) returns "water", "copper" or
nothing for the block that far away. Copper saves ice if it touches the reactor
and water touches it. ]]
function reactor.surroundings(at)
	local cube, water, coppers = {}, 0, 0
	for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do
		if x ~= 0 or y ~= 0 or z ~= 0 then
			local found = at(x, y, z)
			cube[x * 9 + y * 3 + z] = found
			if found == "water" then water = water + 1 end
		end
	end end end
	for _, face in ipairs({ 9, 3, 1 }) do
		for _, side in ipairs({ face, -face }) do
			if cube[side] == "copper" then
				for _, step in ipairs({ 9, 3, 1 }) do
					if step ~= face and (cube[side + step] == "water" or cube[side - step] == "water") then
						coppers = coppers + 1
						break
					end
				end
			end
		end
	end
	return { water = water, coppers = coppers }
end

---------------------------------------------------------- as text, for the block

local FLAGS = { "on", "paused", "lock", "tripped" }

function reactor.save(state)
	local flags, slots = {}, {}
	for i, flag in ipairs(FLAGS) do flags[i] = state[flag] and "1" or "0" end
	for i, piece in ipairs(state.grid) do
		slots[i] = ("%s%s %.4f %.4f %.4f %.4f"):format(piece, state.want[i], state.heat[i], state.left[i],
			state.kept.I[i] or -1, state.kept.K[i] or -1)
	end
	return ("%s %d %.4f|%s|%s"):format(table.concat(flags), state.time, state.last,
		table.concat(slots, ";"), table.concat(state.chart, " "))
end

function reactor.load(text, rules)
	local state = reactor.new(rules)
	local flags, time, last, slots, chart = text:match("^([01]+) (%d+) (%S+)|([^|]*)|([^|]*)$")
	if not flags then return state end
	for i, flag in ipairs(FLAGS) do state[flag] = flags:sub(i, i) == "1" end
	state.time, state.last = tonumber(time), tonumber(last)
	local i = 0
	for slot in slots:gmatch("[^;]+") do
		i = i + 1
		local piece, want, heat, left, ice, coolant = slot:match("^(.)(.) (%S+) (%S+) (%S+) (%S+)$")
		if not piece or i > #state.grid then break end
		state.grid[i], state.want[i], state.heat[i], state.left[i] = piece, want, tonumber(heat), tonumber(left)
		state.kept.I[i] = tonumber(ice) >= 0 and tonumber(ice) or nil
		state.kept.K[i] = tonumber(coolant) >= 0 and tonumber(coolant) or nil
	end
	for point in chart:gmatch("%S+") do state.chart[#state.chart + 1] = tonumber(point) end
	return state
end

return reactor
