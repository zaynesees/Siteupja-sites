--[[
	Sunset City RP - server entry point.
	Loads every service, runs Init() on all of them, then Start() on all of them.
	  Init():  set up state, no cross-service calls that yield
	  Start(): connect events, start loops; other services are ready by now
]]

local RunService = game:GetService("RunService")

local Services = script.Services

-- Order matters: DataService first so profiles exist before anything reads them.
local LOAD_ORDER = {
	"DataService",
	"MoneyService",
	"CustomizationService",
	"JobService",
	"HouseService",
	"VehicleService",
}

local loaded = {}
for _, name in LOAD_ORDER do
	local service = require(Services:WaitForChild(name))
	loaded[name] = service
end

for _, name in LOAD_ORDER do
	local service = loaded[name]
	if service.Init then
		service:Init()
	end
end

-- In Studio, build a tiny test world if the map has no plots/spawns/job tasks yet.
if RunService:IsStudio() then
	require(script.DevWorld).BuildIfEmpty()
end

for _, name in LOAD_ORDER do
	local service = loaded[name]
	if service.Start then
		task.spawn(service.Start, service)
	end
end

print("[Sunset City RP] Server ready")
