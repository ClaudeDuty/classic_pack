-- How machines spend energy on operations. Pure Lua, whole numbers only.
local work = {}

local function round(x) return math.floor(x + 0.5) end

--[[ Numbers of a machine with its upgrades in place.
base: power (EU per tick), operation (EU), capacity, max_input
counts: how many of each upgrade, { overclocker =, energy_storage =, transformer = }
returns ticks and EU for one operation, the capacity of the buffer, and the
strongest packet it takes ]]
function work.stats(base, counts, upgrades)
	local time = upgrades.overclocker.time ^ (counts.overclocker or 0)
	local power = upgrades.overclocker.power ^ (counts.overclocker or 0)
	return {
		ticks = math.max(1, round(base.operation / base.power * time)),
		operation = round(base.operation * time * power),
		capacity = base.capacity + (counts.energy_storage or 0) * upgrades.energy_storage.capacity,
		max_input = math.min(math.max(base.max_input, upgrades.transformer.highest),
			base.max_input * upgrades.transformer.voltage ^ (counts.transformer or 0)),
	}
end

-- Ticks already done, when an operation gets longer or shorter.
function work.rescale(done, old_ticks, new_ticks)
	if old_ticks == new_ticks then return done end
	if old_ticks <= 0 then return 0 end
	return math.floor(done * new_ticks / old_ticks)
end

--[[ Works for up to `ticks` ticks and returns how many were used.
state: eu, done (ticks into the current operation)
job(): "ready", "blocked" while there is no room for the result, or nil when
there is nothing to do
finish(): called at the end of each operation ]]
function work.run(state, ticks, stats, job, finish)
	local worked = 0
	-- EU paid by the time `done` ticks are over.
	local function paid(done) return math.floor(done * stats.operation / stats.ticks) end

	while worked < ticks do
		local answer = job()
		if not answer then state.done = 0 end
		if answer ~= "ready" then break end

		local last = math.ceil((state.eu + paid(state.done) + 1) * stats.ticks / stats.operation) - 1
		local step = math.min(ticks - worked, stats.ticks - state.done, last - state.done)
		if step <= 0 then break end
		state.eu = state.eu - (paid(state.done + step) - paid(state.done))
		state.done = state.done + step
		worked = worked + step
		if state.done >= stats.ticks then
			state.done = 0
			finish()
		end
	end
	return worked
end

return work
