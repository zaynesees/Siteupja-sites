--[[
	DevWorld.luau  (Studio only)
	If your map doesn't have plots, vehicle spawns or job tasks yet, this builds
	a small labelled test area so every system works the moment you press Play.
	It never runs in a live server, and it skips anything your map already has.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Jobs = require(Shared.Config.Jobs)
local Format = require(Shared.Format)

local DevWorld = {}

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function label(target: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 36)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.MaxDistance = 80

	local text_ = Instance.new("TextLabel")
	text_.Size = UDim2.fromScale(1, 1)
	text_.BackgroundTransparency = 1
	text_.TextColor3 = Color3.new(1, 1, 1)
	text_.TextStrokeTransparency = 0.4
	text_.Font = Enum.Font.GothamBold
	text_.TextScaled = true
	text_.Text = text
	text_.Parent = gui

	gui.Parent = target
end

function DevWorld.BuildIfEmpty()
	local folder = Instance.new("Folder")
	folder.Name = "DevWorld"
	local built = {}

	if not workspace:FindFirstChild("Baseplate") then
		part({
			Name = "DevGround",
			Size = Vector3.new(600, 2, 600),
			Position = Vector3.new(0, -1, 0),
			Color = Color3.fromRGB(96, 140, 80),
			Material = Enum.Material.Grass,
		}, folder)
	end

	-- 6 house plots in a row along a "street"
	if #CollectionService:GetTagged("HousePlot") == 0 then
		for i = 1, 6 do
			local plot = part({
				Name = string.format("Plot%02d", i),
				Size = Vector3.new(70, 1, 64),
				Position = Vector3.new(-200 + (i - 1) * 80, 0.5, 120),
				Color = Color3.fromRGB(110, 160, 90),
				Material = Enum.Material.Grass,
			}, folder)
			CollectionService:AddTag(plot, "HousePlot")
		end
		table.insert(built, "6 plots")
	end

	-- Vehicle spawns along the road
	if #CollectionService:GetTagged("VehicleSpawn") == 0 then
		part({
			Name = "Road",
			Size = Vector3.new(500, 0.4, 30),
			Position = Vector3.new(0, 0.2, 60),
			Color = Color3.fromRGB(45, 45, 50),
			Material = Enum.Material.Asphalt,
		}, folder)
		for i = 1, 4 do
			local spawnPad = part({
				Name = `VehicleSpawn{i}`,
				Size = Vector3.new(10, 0.2, 16),
				CFrame = CFrame.new(-90 + (i - 1) * 60, 0.5, 60) * CFrame.Angles(0, math.rad(90), 0),
				Color = Color3.fromRGB(255, 200, 60),
				Transparency = 0.5,
				CanCollide = false,
			}, folder)
			CollectionService:AddTag(spawnPad, "VehicleSpawn")
		end
		table.insert(built, "4 vehicle spawns")
	end

	-- One task pad per job, near the world spawn
	if #CollectionService:GetTagged("JobTask") == 0 then
		local x = -((#Format.Sorted(Jobs) - 1) * 14) / 2
		for _, entry in Format.Sorted(Jobs) do
			local pad = part({
				Name = `{entry.Id}Task`,
				Size = Vector3.new(4, 4, 4),
				Position = Vector3.new(x, 2, -30),
				Color = BrickColor.new(entry.Info.TeamColor).Color,
				Material = Enum.Material.Neon,
			}, folder)
			pad:SetAttribute("JobId", entry.Id)
			CollectionService:AddTag(pad, "JobTask")
			label(pad, entry.Info.DisplayName)
			x += 14
		end
		table.insert(built, "job task pads")
	end

	if #folder:GetChildren() > 0 then
		folder.Parent = workspace
		print(`[DevWorld] Built test map pieces: {table.concat(built, ", ")}`)
	else
		folder:Destroy()
	end
end

return DevWorld
