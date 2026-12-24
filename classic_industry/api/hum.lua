-- The sounds of working machines. The engine sends a sound only to those who are near
-- when it starts, so each player has loops of their own: they begin when the player
-- comes near or the machine starts, and end when either stops being true.
local ambience = dofile(core.get_modpath("classic_industry") .. "/logic/ambience.lua")
local rules, settings = classic_industry.balance.sounds, classic_industry.settings

local hum = {}
classic_industry.hum = hum

local LASTS = 3 -- seconds a machine counts as working after it said so; it says so every second
local PAUSE = 1.2 -- a machine that rests for a single second goes on sounding
local EVERY = 0.25 -- seconds between looks at the players
local FADE_IN, FADE_OUT = 3, 1.5 -- volume per second

local now = 0
local working = {} -- position hash -> { key, sound, pos, reach, gain, ends }
local hearing = {} -- player name -> position hash -> { handle, gain }

-- A machine says after each second whether it worked. id: its name without "classic_industry:".
function hum.note(pos, id, works)
	local key = core.hash_node_position(pos)
	local entry, sound = working[key], rules.each[id]
	if works and sound then
		if not entry or entry.sound ~= id then
			entry = { key = key, sound = id, pos = vector.new(pos), reach = sound.reach, gain = sound.gain }
			working[key] = entry
		end
		entry.ends = now + LASTS
	elseif entry then
		entry.ends = math.min(entry.ends, now + PAUSE)
	end
end

local function stands(entry)
	local name = "classic_industry:" .. entry.sound
	local there = core.get_node(entry.pos).name
	return there == name or there == name .. "_active"
end

local function play(name, entry, gain)
	return { gain = gain, handle = core.sound_play("classic_industry_" .. entry.sound, {
		to_player = name, pos = entry.pos, gain = gain, fade = FADE_IN, loop = true,
		-- So that two of a kind do not sound like one that is too loud.
		start_time = math.random() * 4,
	}) }
end

-- How loud this player wants a sound, 1 being normal.
local function volume(player, id)
	if settings.machine_volume <= 0 then return 0 end
	return settings.machine_volume
		* classic_lib.options.loudness(player, "classic_industry", { "machine_volume", "volume_" .. id })
end

local function update(player, sources)
	local name = player:get_player_name()
	local mine = hearing[name] or {}
	hearing[name] = mine
	-- What is switched off must not take the place of something else.
	local loud, wanted = {}, {}
	for _, source in ipairs(sources) do
		loud[source.sound] = loud[source.sound] or volume(player, source.sound)
		if loud[source.sound] > 0 then wanted[#wanted + 1] = source end
	end
	local chosen = ambience.choose(vector.offset(player:get_pos(), 0, 1.5, 0), wanted, mine, rules)
	for key, sound in pairs(mine) do
		if not chosen[key] then
			core.sound_fade(sound.handle, FADE_OUT, 0)
			mine[key] = nil
		end
	end
	for key, entry in pairs(chosen) do
		local gain, sound = entry.gain * loud[entry.sound], mine[key]
		if not sound then
			mine[key] = play(name, entry, gain)
		elseif sound.gain ~= gain then
			core.sound_fade(sound.handle, FADE_OUT, gain)
			sound.gain = gain
		end
	end
end

-- One sound alone for some seconds, to choose its volume.
local TRY = 4 -- seconds
local trying = {} -- player name -> { id, handle }

local function stop_trying(name)
	if trying[name] then core.sound_fade(trying[name].handle, FADE_OUT, 0) end
	trying[name] = nil
end

function hum.try(player, id)
	local name = player:get_player_name()
	stop_trying(name)
	local gain = rules.each[id].gain * volume(player, id)
	if gain <= 0 then return end
	local this = { id = id, handle = core.sound_play("classic_industry_" .. id,
		{ to_player = name, gain = gain, fade = FADE_IN, loop = true }) }
	trying[name] = this
	core.after(TRY, function() if trying[name] == this then stop_trying(name) end end)
end

-- The player changed a volume: what they try out follows at once.
function hum.retune(player)
	local name = player:get_player_name()
	local this = trying[name]
	if not this then return end
	local gain = rules.each[this.id].gain * volume(player, this.id)
	if gain > 0 then core.sound_fade(this.handle, FADE_OUT, gain) else stop_trying(name) end
end

local wait = 0
function hum.step(dtime, players)
	now, wait = now + dtime, wait + dtime
	if wait < EVERY then return end
	wait = 0
	local sources = {}
	for key, entry in pairs(working) do
		if entry.ends < now or not stands(entry) then
			working[key] = nil
		else
			sources[#sources + 1] = entry
		end
	end
	for _, player in ipairs(players) do update(player, sources) end
end

function hum.forget(name) hearing[name], trying[name] = nil, nil end

core.register_globalstep(function(dtime) hum.step(dtime, core.get_connected_players()) end)
core.register_on_leaveplayer(function(player) hum.forget(player:get_player_name()) end)
