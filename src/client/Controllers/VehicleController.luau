--[[
	VehicleController.luau
	Vehicles panel: your garage (spawn / park) and the dealership.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Vehicles = require(Shared.Config.Vehicles)
local Format = require(Shared.Format)

local Kit = require(script.Parent.Parent.UI.Kit)
local State = require(script.Parent.StateController)
local Menu = require(script.Parent.MenuController)
local Notify = require(script.Parent.NotifyController)

local T = Kit.Theme

local VehicleController = {}

local function renderVehicles(content: ScrollingFrame)
	local state = State.Current
	if not state then
		Kit.label("Loading...", { Parent = content })
		return
	end

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	Kit.header("MY GARAGE", nextOrder()).Parent = content
	if state.ActiveVehicle then
		local parked = Kit.card(nextOrder())
		parked.Parent = content
		local info = Vehicles[state.ActiveVehicle]
		Kit.label(`{info and info.DisplayName or state.ActiveVehicle} is out.`, { LayoutOrder = 1 }).Parent = parked
		Kit.button("Park it", function()
			Notify.Request("DespawnVehicle")
		end, { LayoutOrder = 2, Parent = parked }, "secondary")
	end

	local sorted = Format.Sorted(Vehicles)
	for _, entry in sorted do
		if state.OwnedVehicles[entry.Id] then
			local card = Kit.card(nextOrder())
			card.Parent = content
			Kit.label(entry.Info.DisplayName, { Font = T.FontBold, TextSize = 17, LayoutOrder = 1 }).Parent = card
			Kit.label(entry.Info.Category, { TextSize = 13, TextColor3 = T.Muted, LayoutOrder = 2 }).Parent = card
			Kit.button("Spawn", function()
				Notify.Request("SpawnVehicle", entry.Id)
			end, { LayoutOrder = 3, Parent = card })
		end
	end

	Kit.header("DEALERSHIP", nextOrder()).Parent = content
	local anyForSale = false
	for _, entry in sorted do
		if not state.OwnedVehicles[entry.Id] then
			anyForSale = true
			local card = Kit.card(nextOrder())
			card.Parent = content
			Kit.label(entry.Info.DisplayName, { Font = T.FontBold, TextSize = 17, LayoutOrder = 1 }).Parent = card
			Kit.label(`{entry.Info.Category}  •  {Format.Money(entry.Info.Price)}`, {
				TextSize = 13,
				TextColor3 = T.Muted,
				LayoutOrder = 2,
			}).Parent = card
			Kit.button(`Buy {Format.Money(entry.Info.Price)}`, function()
				Notify.Request("BuyVehicle", entry.Id)
			end, { LayoutOrder = 3, Size = UDim2.fromOffset(150, 34), Parent = card })
		end
	end
	if not anyForSale then
		Kit.label("You own every vehicle. Collector status unlocked. 🏆", { LayoutOrder = nextOrder() }).Parent = content
	end
end

function VehicleController:Start()
	Menu:AddPanel({ Id = "Vehicles", Title = "Vehicles", Icon = "🚗", Order = 3, Render = renderVehicles })
end

return VehicleController
