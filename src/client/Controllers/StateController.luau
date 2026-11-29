--[[
	StateController.luau
	Holds the latest player state sent by the server.
	  State.Current           -> latest state table (or nil while loading)
	  State:Observe(callback) -> callback(state) now (if loaded) and on every change
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))

local State = {}
State.Current = nil :: { [string]: any }?

local listeners: { (any) -> () } = {}

local function set(newState)
	State.Current = newState
	for _, callback in listeners do
		task.spawn(callback, newState)
	end
end

function State:Observe(callback: (any) -> ())
	table.insert(listeners, callback)
	if State.Current then
		task.spawn(callback, State.Current)
	end
end

function State:Init()
	Net.Event("StateChanged").OnClientEvent:Connect(set)
end

function State:Start()
	task.spawn(function()
		local ok, initial = Net.Function("GetState"):InvokeServer()
		if ok and initial and not State.Current then
			set(initial)
		end
	end)
end

return State
