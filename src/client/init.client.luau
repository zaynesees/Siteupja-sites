--[[
	Sunset City RP - client entry point.
	Same lifecycle as the server: Init() everything, then Start() everything.
]]

local Controllers = script.Controllers

local LOAD_ORDER = {
	"StateController",
	"NotifyController",
	"MenuController",
	"MoneyController",
	"JobController",
	"HouseController",
	"VehicleController",
	"CustomizationController",
}

local loaded = {}
for _, name in LOAD_ORDER do
	loaded[name] = require(Controllers:WaitForChild(name))
end

for _, name in LOAD_ORDER do
	local controller = loaded[name]
	if controller.Init then
		controller:Init()
	end
end

for _, name in LOAD_ORDER do
	local controller = loaded[name]
	if controller.Start then
		task.spawn(controller.Start, controller)
	end
end
