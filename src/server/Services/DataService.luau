--[[
	DataService.luau
	Loads, caches and saves player profiles, and pushes state to clients.

	Saved profile (DataStore):  Cash, Bank, OwnedHouses, EquippedHouse,
	                            OwnedVehicles, Outfit, Stats
	Session state (not saved):  Job, PlotName, ActiveVehicle

	Other services:
	  DataService:Get(player)        -> profile or nil (nil = not loaded yet)
	  DataService:GetSession(player) -> session table or nil
	  DataService:Push(player)       -> send fresh state to that client
	  DataService.ProfileLoaded      -> BindableEvent fired with (player, profile)

	NOTE: For a live game with lots of players, consider swapping the storage
	layer for ProfileStore (session locking). The public API above can stay the same.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Customization = require(Shared.Config.Customization)
local Net = require(Shared.Net)

local STORE_NAME = "SunsetCityRP_PlayerData_v1"
local MAX_RETRIES = 3
local SCHEMA_VERSION = 1

local DataService = {}
DataService.ProfileLoaded = Instance.new("BindableEvent")

local store: DataStore? = nil
local profiles: { [Player]: { [string]: any } } = {}
local sessions: { [Player]: { [string]: any } } = {}
local canSave: { [Player]: boolean } = {}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function makeTemplate()
	return {
		Version = SCHEMA_VERSION,
		Cash = Economy.StartingCash,
		Bank = Economy.StartingBank,
		OwnedHouses = { StarterBungalow = true },
		EquippedHouse = "StarterBungalow",
		OwnedVehicles = { [Economy.StarterVehicle] = true },
		Outfit = deepCopy(Customization.Default),
		Stats = {
			TasksCompleted = 0,
			MinutesWorked = 0,
			TotalEarned = 0,
		},
	}
end

-- Fill in any keys added to the template since this profile was saved.
local function reconcile(data: { [string]: any }, template: { [string]: any })
	for key, value in template do
		if data[key] == nil then
			data[key] = deepCopy(value)
		elseif type(value) == "table" and type(data[key]) == "table" then
			reconcile(data[key], value)
		end
	end
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T?)
	for attempt = 1, MAX_RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`[DataService] {label} failed (attempt {attempt}/{MAX_RETRIES}): {result}`)
		if attempt < MAX_RETRIES then
			task.wait(attempt * 2)
		end
	end
	return false, nil
end

local function loadProfile(player: Player)
	local data
	local saveAllowed = false

	if store then
		local ok, stored = withRetries(`Load {player.Name}`, function()
			return (store :: DataStore):GetAsync(keyFor(player))
		end)
		if ok then
			data = stored or makeTemplate()
			saveAllowed = true
		else
			-- Never save over real data we failed to read.
			data = makeTemplate()
			Net.Event("Notify"):FireClient(
				player,
				"Couldn't load your save. Progress this session won't be saved.",
				"error"
			)
		end
	else
		data = makeTemplate()
	end

	if not player.Parent then
		return -- left while loading
	end

	reconcile(data, makeTemplate())
	profiles[player] = data
	sessions[player] = { Job = nil, PlotName = nil, ActiveVehicle = nil }
	canSave[player] = saveAllowed

	DataService.ProfileLoaded:Fire(player, data)
	DataService:Push(player)
end

function DataService:Save(player: Player)
	local data = profiles[player]
	if not data or not canSave[player] or not store then
		return
	end
	local snapshot = deepCopy(data)
	withRetries(`Save {player.Name}`, function()
		return (store :: DataStore):UpdateAsync(keyFor(player), function()
			return snapshot
		end)
	end)
end

function DataService:Get(player: Player): { [string]: any }?
	return profiles[player]
end

function DataService:GetSession(player: Player): { [string]: any }?
	return sessions[player]
end

-- Yields until the profile is loaded (or the player leaves -> nil).
function DataService:WaitFor(player: Player): { [string]: any }?
	while player.Parent and not profiles[player] do
		task.wait(0.1)
	end
	return profiles[player]
end

-- Everything the client UI needs, in one table.
function DataService:BuildState(player: Player)
	local data = profiles[player]
	local session = sessions[player]
	if not data or not session then
		return nil
	end
	return {
		Cash = data.Cash,
		Bank = data.Bank,
		OwnedHouses = data.OwnedHouses,
		EquippedHouse = data.EquippedHouse,
		OwnedVehicles = data.OwnedVehicles,
		Outfit = data.Outfit,
		Stats = data.Stats,
		Job = session.Job,
		PlotName = session.PlotName,
		ActiveVehicle = session.ActiveVehicle,
	}
end

function DataService:Push(player: Player)
	local state = self:BuildState(player)
	if state then
		Net.Event("StateChanged"):FireClient(player, state)
	end
end

function DataService:Notify(player: Player, message: string, kind: string?)
	Net.Event("Notify"):FireClient(player, message, kind or "info")
end

function DataService:Init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
		-- In Studio, API access is often off: probe once instead of retrying on every join.
		if RunService:IsStudio() then
			local probeOk = pcall(function()
				return result:GetAsync("__studio_probe")
			end)
			if not probeOk then
				store = nil
				warn("[DataService] Studio has no DataStore access; running without saving.")
				warn("[DataService] Enable Game Settings > Security > 'Enable Studio Access to API Services' to test saving.")
			end
		end
	else
		warn("[DataService] DataStores unavailable; running without saving.", result)
		if RunService:IsStudio() then
			warn("[DataService] Enable Game Settings > Security > 'Enable Studio Access to API Services' to test saving.")
		end
	end

	Net.Handle("GetState", function(player)
		local profile = DataService:WaitFor(player)
		if not profile then
			return false, nil
		end
		return true, DataService:BuildState(player)
	end, 0)
end

function DataService:Start()
	Players.PlayerAdded:Connect(loadProfile)
	for _, player in Players:GetPlayers() do
		task.spawn(loadProfile, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		self:Save(player)
		profiles[player] = nil
		sessions[player] = nil
		canSave[player] = nil
	end)

	-- Autosave
	task.spawn(function()
		while true do
			task.wait(Economy.AutosaveInterval)
			for player in profiles do
				task.spawn(self.Save, self, player)
			end
		end
	end)

	-- Save everyone on shutdown (server gets ~30s).
	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				self:Save(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
