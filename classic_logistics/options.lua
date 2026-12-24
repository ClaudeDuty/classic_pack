-- What each player can set about this mod.
local S = core.get_translator("classic_logistics")
local options, device = classic_lib.options, classic_logistics.device
if not device.sounds then return end

local list = {
	options.volume("device_volume", S("All of them"), { icon = "classic_logistics:item_tube",
		try = function(player) device.try(player, "item_extractor") end }),
}
for i, id in ipairs({ "item_extractor", "sorter", "fluid_extractor" }) do
	local item = "classic_logistics:" .. id
	list[i + 1] = options.volume("volume_" .. id, core.registered_items[item].description, {
		icon = item, try = function(player) device.try(player, id) end,
	})
end

options.register("classic_logistics", {
	title = S("Classic Logistics"), icon = "classic_logistics:item_extractor", order = 3,
	pages = { {
		title = S("Sounds"),
		text = { S("Heard when one of them starts to move something after a rest.") },
		options = list,
	} },
})
