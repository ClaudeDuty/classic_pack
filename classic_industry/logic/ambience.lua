-- Which of the sounds around a player are worth playing. Pure, see spec/ambience_spec.lua.
local ambience = {}

--[[ ear        where the player hears
sources         list of { key, sound, pos, reach }
playing         set of the keys this player hears now; those win when it is close
rules           per_sound: most of one kind; most: of all; stay: blocks by which what
                plays may be farther away than something new
Returns the chosen ones, as key -> source. ]]
function ambience.choose(ear, sources, playing, rules)
	local near = {}
	for _, source in ipairs(sources) do
		local p = source.pos
		local distance = math.sqrt((p.x - ear.x) ^ 2 + (p.y - ear.y) ^ 2 + (p.z - ear.z) ^ 2)
		if playing[source.key] then distance = distance - rules.stay end
		if distance <= source.reach then near[#near + 1] = { distance = distance, source = source } end
	end
	table.sort(near, function(a, b) return a.distance < b.distance end)

	local chosen, count, of = {}, 0, {}
	for _, entry in ipairs(near) do
		local source = entry.source
		local same = of[source.sound] or 0
		if count < rules.most and same < rules.per_sound then
			chosen[source.key] = source
			count, of[source.sound] = count + 1, same + 1
		end
	end
	return chosen
end

return ambience
