-- Items that hold energy, one for each voltage.
local S = core.get_translator("classic_industry")
local item_power, names = classic_industry.item_power, classic_lib.compat.names
local CI = "classic_industry:"

local function battery(id, description, help)
	local power, name = classic_industry.balance.items[id], CI .. id
	core.register_tool(name, {
		description = description,
		_tt_help = item_power.tooltip(power),
		_doc_items_longdesc = help,
		inventory_image = "classic_industry_" .. id .. ".png",
		groups = { tool = 1, disable_repair = 1 },
		-- A grindstone must not make energy out of nothing.
		_on_repair = function(stack) item_power.set(stack, 0) end,
	})
	item_power.register(name, power, { gives = true })
end

battery("re_battery", S("RE-Battery"), S("A rechargeable battery. Charge it in a Generator or a BatBox."))
battery("energy_crystal", S("Energy Crystal"), S("Holds as much as ten RE-Batteries. Charge it in a CESU or an MFE."))
battery("lapotron_crystal", S("Lapotron Crystal"), S("Holds as much as ten Energy Crystals. Charge it in an MFSU."))

local tin, red, lapis = CI .. "tin_ingot", names.redstone, names.lapis
local circuit = CI .. "electronic_circuit"
core.register_craft({
	output = item_power.empty_stack(CI .. "re_battery"),
	recipe = { { "", CI .. "insulated_copper_cable", "" }, { tin, red, tin }, { tin, red, tin } },
})
core.register_craft({
	output = item_power.empty_stack(CI .. "lapotron_crystal"),
	recipe = { { lapis, circuit, lapis }, { lapis, CI .. "energy_crystal", lapis }, { lapis, circuit, lapis } },
})
