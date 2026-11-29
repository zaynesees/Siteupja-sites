--[[
	HouseController.luau
	Houses panel: go home, move between owned houses, buy new ones.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Houses = require(Shared.Config.Houses)
local Format = require(Shared.Format)

local Kit = require(script.Parent.Parent.UI.Kit)
local State = require(script.Parent.StateController)
local Menu = require(script.Parent.MenuController)
local Notify = require(script.Parent.NotifyController)

local T = Kit.Theme

local HouseController = {}

local function renderHouses(content: ScrollingFrame)
	local state = State.Current
	if not state then
		Kit.label("Loading...", { Parent = content })
		return
	end

	local home = Kit.card(0)
	home.Parent = content
	Kit.header("YOUR PLOT", 0).Parent = home
	Kit.label(
		if state.PlotName then `You live on {state.PlotName}.` else "No free plot on this server right now.",
		{ LayoutOrder = 1 }
	).Parent =
		home
	if state.PlotName then
		Kit.button("🏠 Go Home", function()
			Notify.Request("GoHome")
		end, { LayoutOrder = 2, Parent = home })
	end

	for index, entry in Format.Sorted(Houses) do
		local info = entry.Info
		local owned = state.OwnedHouses[entry.Id] == true
		local equipped = state.EquippedHouse == entry.Id

		local card = Kit.card(index)
		card.Parent = content
		Kit.label(info.DisplayName, { Font = T.FontBold, TextSize = 18, LayoutOrder = 1 }).Parent = card
		Kit.label(
			if owned then "Owned" elseif info.Price == 0 then "Free" else Format.Money(info.Price),
			{ TextSize = 14, TextColor3 = if owned then T.Success else T.Muted, LayoutOrder = 2 }
		).Parent =
			card

		if equipped then
			Kit.button("Living here", nil, { LayoutOrder = 3, Parent = card }, "disabled")
		elseif owned then
			Kit.button("Move In", function()
				Notify.Request("EquipHouse", entry.Id)
			end, { LayoutOrder = 3, Parent = card }, "secondary")
		else
			Kit.button(`Buy {Format.Money(info.Price)}`, function()
				Notify.Request("BuyHouse", entry.Id)
			end, { LayoutOrder = 3, Size = UDim2.fromOffset(150, 34), Parent = card })
		end
	end
end

function HouseController:Start()
	Menu:AddPanel({ Id = "Houses", Title = "Houses", Icon = "🏡", Order = 2, Render = renderHouses })
end

return HouseController
