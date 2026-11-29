--[[
	Net.luau
	Single place that defines every remote. The server creates them; clients wait
	for them. Server handlers get rate limiting and error isolation for free.

	Server:  Net.Handle("BuyHouse", function(player, houseId) return true, "Bought!" end)
	         Net.Event("Notify"):FireClient(player, "Hello")
	Client:  local ok, msg = Net.Function("BuyHouse"):InvokeServer("ModernVilla")
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Client -> server requests. Each handler returns (success: boolean, message: string?)
local FUNCTIONS = {
	"GetState",
	-- Money
	"BankTransfer",
	-- Jobs
	"ClockIn",
	"ClockOut",
	-- Houses
	"BuyHouse",
	"EquipHouse",
	"GoHome",
	-- Vehicles
	"BuyVehicle",
	"SpawnVehicle",
	"DespawnVehicle",
	-- Customization
	"SaveOutfit",
}

-- Server -> client pushes
local EVENTS = {
	"StateChanged", -- (state table)
	"Notify", -- (message: string, kind: "info" | "success" | "error")
}

local IS_SERVER = RunService:IsServer()
local FOLDER_NAME = "Remotes"

local Net = {}

local folder: Folder
if IS_SERVER then
	folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME

	for _, name in FUNCTIONS do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in EVENTS do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end

	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

function Net.Function(name: string): RemoteFunction
	local remote = if IS_SERVER then folder:FindFirstChild(name) else folder:WaitForChild(name, 10)
	assert(remote and remote:IsA("RemoteFunction"), `Unknown RemoteFunction "{name}" (add it to Net.FUNCTIONS)`)
	return remote
end

function Net.Event(name: string): RemoteEvent
	local remote = if IS_SERVER then folder:FindFirstChild(name) else folder:WaitForChild(name, 10)
	assert(remote and remote:IsA("RemoteEvent"), `Unknown RemoteEvent "{name}" (add it to Net.EVENTS)`)
	return remote
end

--[[
	Server only. Binds a handler with:
	  - per-player cooldown (default 0.3s) to stop remote spam
	  - pcall so one broken handler never errors back into the client
]]
function Net.Handle(name: string, handler: (Player, ...any) -> (boolean, string?), cooldown: number?)
	assert(IS_SERVER, "Net.Handle can only be called on the server")

	local remote = Net.Function(name)
	local minGap = cooldown or 0.3
	local lastCall: { [Player]: number } = {}

	remote.OnServerInvoke = function(player: Player, ...)
		local now = os.clock()
		local last = lastCall[player]
		if last and now - last < minGap then
			return false, "Slow down a little!"
		end
		lastCall[player] = now

		local ok, success, message = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] {name} handler errored for {player.Name}: {success}`)
			return false, "Something went wrong. Try again."
		end
		return success, message
	end

	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
end

return Net
