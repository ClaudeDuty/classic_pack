-- What each player can set about this mod.
local S = core.get_translator("classic_industry")
local options, hum = classic_lib.options, classic_industry.hum

local function volumes(ids)
	local list = {}
	for i, id in ipairs(ids) do
		local item = "classic_industry:" .. id
		list[i] = options.volume("volume_" .. id, core.registered_items[item].description, {
			icon = item, try = function(player) hum.try(player, id) end,
		})
	end
	return list
end

options.register("classic_industry", {
	title = S("Classic Industry"), icon = "classic_industry:macerator", order = 2,
	changed = function(player) hum.retune(player) end,
	pages = {
		{
			title = S("Sounds"),
			text = {
				S("How loud everything is that works. The other pages set each kind by itself."),
				S("The alarm of a reactor always sounds."),
			},
			options = {
				options.volume("machine_volume", S("All machines and generators"), {
					icon = "classic_industry:machine_block", try = function(player) hum.try(player, "macerator") end,
				}),
			},
		},
		{
			title = S("Volume of machines"),
			options = volumes({ "macerator", "extractor", "compressor", "electric_furnace", "recycler", "pump" }),
		},
		{
			title = S("Volume of generators"),
			options = volumes({ "generator", "geothermal_generator", "water_mill", "wind_mill", "reactor" }),
		},
	},
})
