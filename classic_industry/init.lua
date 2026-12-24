-- Classic Industry: electric machines, the energy between them and what they make.
classic_industry = {}

local settings = core.settings

classic_industry.settings = {
	machine_explosions = settings:get_bool("classic_industry_machine_explosions", true),
	reactor_meltdown = settings:get_bool("classic_industry_reactor_meltdown", true),
	machine_volume = math.max(0, math.min(2, tonumber(settings:get("classic_industry_machine_volume")) or 1)),
	max_network_size = tonumber(settings:get("classic_industry_max_network_size")) or 4096,
}

local MP = core.get_modpath("classic_industry")
classic_industry.balance = dofile(MP .. "/logic/balance.lua")

for _, file in ipairs({
	"api/energy", "api/item_power", "api/hum", "api/machine",
	"content/ores", "content/materials", "content/bronze", "content/rubber",
	"content/cables", "content/battery", "content/generator", "content/generators", "content/storage",
	"content/transformers",
	"content/cells", "content/upgrades", "content/scrap", "content/processing", "content/pump", "content/teleporter",
	"content/protection",
	"content/electric_tools", "content/jetpacks", "content/nano",
	"content/laser", "content/scanners", "content/goggles",
	"content/reactor",
	"options", "guide",
}) do
	dofile(MP .. "/" .. file .. ".lua")
end
