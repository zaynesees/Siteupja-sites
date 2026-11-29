--[[
	HouseService.luau
	Plots and houses.

	Map setup: put flat BaseParts tagged "HousePlot" in the Workspace (the top
	surface is the build area, front = the part's -Z / LookVector side).
	Every player is given a free plot when they join and their equipped house
	is built on it. Plots are released when they leave.

	House models live in ServerStorage.HouseModels (see Config/Houses).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Houses = require(Shared.Config.Houses)
local Format = require(Shared.Format)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)

local PLOT_TAG = "HousePlot"

local HouseService = {}

local plotOwner: { [BasePart]: Player } = {}
local playerPlot: { [Player]: BasePart } = {}
local houseModels: { [Player]: Model } = {}
local housesFolder: Folder

local function getPlots(): { BasePart }
	local plots = {}
	for _, instance in CollectionService:GetTagged(PLOT_TAG) do
		if instance:IsA("BasePart") then
			table.insert(plots, instance)
		end
	end
	table.sort(plots, function(a, b)
		return a.Name < b.Name
	end)
	return plots
end

local function plotTop(plot: BasePart): CFrame
	return plot.CFrame * CFrame.new(0, plot.Size.Y / 2, 0)
end

-- A simple box house so the game is testable before real builds exist.
local function buildPlaceholder(info: Houses.HouseInfo): Model
	local model = Instance.new("Model")

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 1, 1)
	root.Transparency = 1
	root.CanCollide = false
	root.Anchored = true
	root.CFrame = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root

	local size = info.Footprint
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = size
	body.Color = info.Color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CFrame = CFrame.new(0, size.Y / 2, 0)
	body.Parent = model

	local roof = Instance.new("WedgePart")
	roof.Name = "Roof"
	roof.Size = Vector3.new(size.X + 2, size.Y * 0.4, size.Z / 2 + 1)
	roof.Color = Color3.fromRGB(120, 72, 56)
	roof.Anchored = true
	roof.CFrame = CFrame.new(0, size.Y + roof.Size.Y / 2, -roof.Size.Z / 2)
	roof.Parent = model

	local roofBack = roof:Clone()
	roofBack.CFrame = CFrame.new(0, size.Y + roof.Size.Y / 2, roof.Size.Z / 2) * CFrame.Angles(0, math.pi, 0)
	roofBack.Parent = model

	local door = Instance.new("Part")
	door.Name = "Door"
	door.Size = Vector3.new(5, 8, 0.4)
	door.Color = Color3.fromRGB(90, 60, 40)
	door.Anchored = true
	door.CanCollide = false
	door.CFrame = CFrame.new(0, 4, -size.Z / 2 - 0.2)
	door.Parent = model

	return model
end

local function setSign(plot: BasePart, text: string?)
	local sign = plot:FindFirstChild("OwnerSign") :: BillboardGui?
	if not text then
		if sign then
			sign:Destroy()
		end
		return
	end
	if not sign then
		local gui = Instance.new("BillboardGui")
		gui.Name = "OwnerSign"
		gui.Size = UDim2.fromOffset(220, 40)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 4, plot.Size.Z / 2)
		gui.MaxDistance = 120
		gui.AlwaysOnTop = false

		local label = Instance.new("TextLabel")
		label.Name = "Label"
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 0.3
		label.BackgroundColor3 = Color3.fromRGB(30, 22, 40)
		label.TextColor3 = Color3.fromRGB(255, 214, 160)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.Parent = gui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = label

		gui.Parent = plot
		sign = gui
	end
	((sign :: BillboardGui):FindFirstChild("Label") :: TextLabel).Text = text
end

function HouseService:BuildHouse(player: Player)
	local data = DataService:Get(player)
	local plot = playerPlot[player]
	if not data or not plot then
		return
	end

	local existing = houseModels[player]
	if existing then
		existing:Destroy()
		houseModels[player] = nil
	end

	local houseId = data.EquippedHouse
	local info = houseId and Houses[houseId]
	if not info then
		return
	end

	local template = ServerStorage:FindFirstChild("HouseModels")
		and ServerStorage.HouseModels:FindFirstChild(info.ModelName)
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		model = buildPlaceholder(info)
	end

	model.Name = `House_{player.UserId}`
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("HouseId", houseId)
	model:PivotTo(plotTop(plot))
	model.Parent = housesFolder
	houseModels[player] = model
end

local function claimPlot(player: Player)
	if playerPlot[player] then
		return
	end
	for _, plot in getPlots() do
		if not plotOwner[plot] then
			plotOwner[plot] = player
			playerPlot[player] = plot
			plot:SetAttribute("OwnerUserId", player.UserId)
			setSign(plot, `{player.DisplayName}'s Home`)

			local session = DataService:GetSession(player)
			if session then
				session.PlotName = plot.Name
			end
			HouseService:BuildHouse(player)
			DataService:Push(player)
			return
		end
	end
	DataService:Notify(player, "All plots are taken on this server. You can still buy houses!", "error")
end

local function releasePlot(player: Player)
	local model = houseModels[player]
	if model then
		model:Destroy()
		houseModels[player] = nil
	end
	local plot = playerPlot[player]
	if plot then
		plotOwner[plot] = nil
		plot:SetAttribute("OwnerUserId", nil)
		setSign(plot, nil)
		playerPlot[player] = nil
	end
end

function HouseService:Init()
	housesFolder = Instance.new("Folder")
	housesFolder.Name = "PlayerHouses"
	housesFolder.Parent = workspace

	Net.Handle("BuyHouse", function(player, houseId)
		local data = DataService:Get(player)
		if not data then
			return false, "Still loading..."
		end
		local info = type(houseId) == "string" and Houses[houseId]
		if not info then
			return false, "That house doesn't exist."
		end
		if data.OwnedHouses[houseId] then
			return false, "You already own this house."
		end
		if not MoneyService:TrySpend(player, info.Price, "House") then
			return false, `You need {Format.Money(info.Price)}.`
		end

		data.OwnedHouses[houseId] = true
		data.EquippedHouse = houseId
		HouseService:BuildHouse(player)
		DataService:Push(player)
		return true, `Welcome to your new {info.DisplayName}!`
	end, 1)

	Net.Handle("EquipHouse", function(player, houseId)
		local data = DataService:Get(player)
		if not data then
			return false, "Still loading..."
		end
		if type(houseId) ~= "string" or not Houses[houseId] or not data.OwnedHouses[houseId] then
			return false, "You don't own that house."
		end
		if data.EquippedHouse == houseId then
			return false, "That's already your house."
		end
		data.EquippedHouse = houseId
		HouseService:BuildHouse(player)
		DataService:Push(player)
		return true, `Moved into your {Houses[houseId].DisplayName}.`
	end, 2)

	Net.Handle("GoHome", function(player)
		local plot = playerPlot[player]
		local character = player.Character
		if not plot then
			return false, "You don't have a plot right now."
		end
		if not character then
			return false, "Respawn first."
		end
		-- Stand at the front edge of the plot, facing the house.
		local front = plotTop(plot) * CFrame.new(0, 3, -plot.Size.Z / 2 + 4) * CFrame.Angles(0, math.pi, 0)
		character:PivotTo(front)
		return true, "Home sweet home."
	end, 3)
end

function HouseService:Start()
	DataService.ProfileLoaded.Event:Connect(claimPlot)
	for _, player in Players:GetPlayers() do
		if DataService:Get(player) then
			claimPlot(player)
		end
	end
	Players.PlayerRemoving:Connect(releasePlot)
end

return HouseService
