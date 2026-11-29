--[[
	VehicleService.luau
	Dealership purchases and spawning owned vehicles.

	Map setup: BaseParts tagged "VehicleSpawn" mark where cars appear (the
	car faces the part's LookVector). Players spawn at the nearest one.
	Vehicle models live in ServerStorage.VehicleModels (see Config/Vehicles).
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Vehicles = require(Shared.Config.Vehicles)
local Format = require(Shared.Format)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)

local SPAWN_TAG = "VehicleSpawn"
local SPAWN_COOLDOWN = 5

local VehicleService = {}

local activeVehicles: { [Player]: Model } = {}
local lastSpawn: { [Player]: number } = {}
local vehiclesFolder: Folder

-- Placeholder so you can test before adding real models. It's a parked car you
-- can sit in; drop a real chassis into ServerStorage.VehicleModels to drive.
local function buildPlaceholder(info: Vehicles.VehicleInfo): Model
	local model = Instance.new("Model")

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Size = Vector3.new(7, 3, 14)
	body.Color = info.Color
	body.Material = Enum.Material.SmoothPlastic
	body.Anchored = true
	body.CFrame = CFrame.new(0, 2.5, 0)
	body.Parent = model
	model.PrimaryPart = body

	local cabin = Instance.new("Part")
	cabin.Name = "Cabin"
	cabin.Size = Vector3.new(6, 2.5, 7)
	cabin.Color = Color3.fromRGB(40, 50, 60)
	cabin.Transparency = 0.3
	cabin.Anchored = true
	cabin.CFrame = CFrame.new(0, 5.25, 1)
	cabin.Parent = model

	for _, offset in { Vector3.new(-3.6, 1, -4.5), Vector3.new(3.6, 1, -4.5), Vector3.new(-3.6, 1, 4.5), Vector3.new(3.6, 1, 4.5) } do
		local wheel = Instance.new("Part")
		wheel.Name = "Wheel"
		wheel.Shape = Enum.PartType.Cylinder
		wheel.Size = Vector3.new(1.2, 2.6, 2.6)
		wheel.Color = Color3.fromRGB(25, 25, 25)
		wheel.Anchored = true
		wheel.CFrame = CFrame.new(offset)
		wheel.Parent = model
	end

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriveSeat"
	seat.Size = Vector3.new(2, 1, 2)
	seat.Transparency = 1
	seat.Anchored = true
	seat.CFrame = CFrame.new(-1.3, 4.5, 1.5)
	seat.Parent = model

	return model
end

local function nearestSpawn(position: Vector3): BasePart?
	local best, bestDist = nil, math.huge
	for _, instance in CollectionService:GetTagged(SPAWN_TAG) do
		if instance:IsA("BasePart") then
			local dist = (instance.Position - position).Magnitude
			if dist < bestDist then
				best, bestDist = instance, dist
			end
		end
	end
	return best
end

function VehicleService:Despawn(player: Player)
	local model = activeVehicles[player]
	if model then
		model:Destroy()
		activeVehicles[player] = nil
	end
	local session = DataService:GetSession(player)
	if session then
		session.ActiveVehicle = nil
	end
end

local function hookSeat(player: Player, model: Model)
	local seat = model:FindFirstChildWhichIsA("VehicleSeat", true)
	if not seat then
		warn(`[VehicleService] {model.Name} has no VehicleSeat`)
		return
	end
	-- Hand physics to the driver for smooth, lag-free driving.
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if seat.Anchored then
			return
		end
		local occupant = seat.Occupant
		local driver = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
		pcall(function()
			if driver then
				seat:SetNetworkOwner(driver)
			else
				seat:SetNetworkOwnershipAuto()
			end
		end)
	end)
end

function VehicleService:Spawn(player: Player, vehicleId: string): (boolean, string?)
	local info = Vehicles[vehicleId]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false, "Respawn first."
	end
	local spawnPart = nearestSpawn(root.Position)
	if not spawnPart then
		return false, "No vehicle spawns on this map yet."
	end

	self:Despawn(player)

	local template = ServerStorage:FindFirstChild("VehicleModels")
		and ServerStorage.VehicleModels:FindFirstChild(info.ModelName)
	local model: Model
	if template and template:IsA("Model") then
		model = template:Clone()
	else
		model = buildPlaceholder(info)
	end

	model.Name = `{vehicleId}_{player.UserId}`
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("VehicleId", vehicleId)
	model:PivotTo(spawnPart.CFrame * CFrame.new(0, spawnPart.Size.Y / 2 + 1, 0))
	model.Parent = vehiclesFolder
	hookSeat(player, model)

	activeVehicles[player] = model
	local session = DataService:GetSession(player)
	if session then
		session.ActiveVehicle = vehicleId
	end
	return true, `Your {info.DisplayName} is ready!`
end

function VehicleService:Init()
	vehiclesFolder = Instance.new("Folder")
	vehiclesFolder.Name = "PlayerVehicles"
	vehiclesFolder.Parent = workspace

	Net.Handle("BuyVehicle", function(player, vehicleId)
		local data = DataService:Get(player)
		if not data then
			return false, "Still loading..."
		end
		local info = type(vehicleId) == "string" and Vehicles[vehicleId]
		if not info then
			return false, "That vehicle doesn't exist."
		end
		if data.OwnedVehicles[vehicleId] then
			return false, "You already own this."
		end
		if not MoneyService:TrySpend(player, info.Price, "Vehicle") then
			return false, `You need {Format.Money(info.Price)}.`
		end
		data.OwnedVehicles[vehicleId] = true
		DataService:Push(player)
		return true, `You bought a {info.DisplayName}! Spawn it from the Vehicles menu.`
	end, 1)

	Net.Handle("SpawnVehicle", function(player, vehicleId)
		local data = DataService:Get(player)
		if not data then
			return false, "Still loading..."
		end
		if type(vehicleId) ~= "string" or not Vehicles[vehicleId] or not data.OwnedVehicles[vehicleId] then
			return false, "You don't own that vehicle."
		end
		local now = os.clock()
		if lastSpawn[player] and now - lastSpawn[player] < SPAWN_COOLDOWN then
			return false, "Wait a moment before spawning again."
		end
		lastSpawn[player] = now

		local ok, message = VehicleService:Spawn(player, vehicleId)
		DataService:Push(player)
		return ok, message
	end, 1)

	Net.Handle("DespawnVehicle", function(player)
		if not activeVehicles[player] then
			return false, "You don't have a vehicle out."
		end
		VehicleService:Despawn(player)
		DataService:Push(player)
		return true, "Vehicle parked."
	end, 1)
end

function VehicleService:Start()
	Players.PlayerRemoving:Connect(function(player)
		local model = activeVehicles[player]
		if model then
			model:Destroy()
		end
		activeVehicles[player] = nil
		lastSpawn[player] = nil
	end)
end

return VehicleService
