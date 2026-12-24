-- Classic Library: what the mods of the pack share. No gameplay rules here.
classic_lib = {}

local MP = core.get_modpath("classic_lib")

classic_lib.sides = dofile(MP .. "/logic/sides.lua")
classic_lib.deliver = dofile(MP .. "/logic/deliver.lua")
classic_lib.thousands = dofile(MP .. "/logic/numbers.lua").thousands

dofile(MP .. "/saver.lua")
dofile(MP .. "/refusals.lua")
dofile(MP .. "/items.lua")
dofile(MP .. "/fluids.lua")
dofile(MP .. "/compat.lua")
dofile(MP .. "/colors.lua")
dofile(MP .. "/networks.lua")
dofile(MP .. "/pipes.lua")
dofile(MP .. "/window.lua")
dofile(MP .. "/tank.lua")
dofile(MP .. "/wrench.lua")
dofile(MP .. "/options.lua")
dofile(MP .. "/guide.lua")
