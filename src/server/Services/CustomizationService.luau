--[[
	CustomizationService.luau
	Saves the player's outfit (whitelisted options only) and applies it, plus any
	job uniform, every time their character spawns.

	Other services:  CustomizationService:Apply(player)  -- re-apply now (e.g. after clocking in)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Customization = require(Shared.Config.Customization)
local Jobs = require(Shared.Config.Jobs)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)

local CustomizationService = {}

local function optionOrDefault(outfit, field: string)
	return Customization.Find(field, outfit[field]) or Customization.Find(field, Customization.Default[field])
end

function CustomizationService:Apply(player: Player)
	local data = DataService:Get(player)
	local session = DataService:GetSession(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not session or not humanoid then
		return
	end
	if not character:IsDescendantOf(workspace) then
		character.AncestryChanged:Wait()
	end

	local outfit = data.Outfit
	local description = humanoid:GetAppliedDescription()

	-- Skin
	local skin = optionOrDefault(outfit, "SkinTone")
	if skin then
		description.HeadColor = skin.Color
		description.TorsoColor = skin.Color
		description.LeftArmColor = skin.Color
		description.RightArmColor = skin.Color
		description.LeftLegColor = skin.Color
		description.RightLegColor = skin.Color
	end

	-- Clothing (AssetId 0 = keep the avatar's own item)
	local shirt = optionOrDefault(outfit, "Shirt")
	if shirt and shirt.AssetId ~= 0 then
		description.Shirt = shirt.AssetId
	end
	local pants = optionOrDefault(outfit, "Pants")
	if pants and pants.AssetId ~= 0 then
		description.Pants = pants.AssetId
	end
	local hair = optionOrDefault(outfit, "Hair")
	if hair and hair.AssetId ~= 0 then
		description.HairAccessory = tostring(hair.AssetId)
	end

	-- Body scale (R15 only, ignored on R6)
	local scale = optionOrDefault(outfit, "BodyScale")
	if scale then
		description.HeightScale = scale.Height
		description.WidthScale = scale.Width
		description.DepthScale = scale.Width
	end

	-- Job uniform overrides personal clothing while clocked in
	local job = session.Job and Jobs[session.Job]
	if job and job.Uniform then
		if job.Uniform.Shirt ~= 0 then
			description.Shirt = job.Uniform.Shirt
		end
		if job.Uniform.Pants ~= 0 then
			description.Pants = job.Uniform.Pants
		end
	end

	local ok, err = pcall(function()
		humanoid:ApplyDescription(description)
	end)
	if not ok then
		warn(`[CustomizationService] ApplyDescription failed for {player.Name}: {err}`)
	end
end

local function onCharacterAdded(player: Player, _character: Model)
	task.defer(CustomizationService.Apply, CustomizationService, player)
end

local function hookPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

function CustomizationService:Init()
	Net.Handle("SaveOutfit", function(player, outfit)
		local data = DataService:Get(player)
		if not data then
			return false, "Still loading..."
		end
		if type(outfit) ~= "table" then
			return false, "Invalid outfit."
		end

		-- Copy only known fields, and only whitelisted ids.
		local clean = {}
		for field in Customization.Fields do
			local id = outfit[field]
			if type(id) ~= "string" or not Customization.Find(field, id) then
				return false, `Invalid choice for {field}.`
			end
			clean[field] = id
		end

		data.Outfit = clean
		DataService:Push(player)
		task.spawn(CustomizationService.Apply, CustomizationService, player)
		return true, "Outfit saved!"
	end, 1)
end

function CustomizationService:Start()
	-- Wait for the profile so the first spawn already wears the saved outfit.
	DataService.ProfileLoaded.Event:Connect(hookPlayer)
	for _, player in Players:GetPlayers() do
		if DataService:Get(player) then
			hookPlayer(player)
		end
	end
end

return CustomizationService
