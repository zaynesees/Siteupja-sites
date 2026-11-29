--[[
	NotifyController.luau
	Toast notifications, plus Notify.Request(): call a server action and show
	its result message automatically.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
local Kit = require(script.Parent.Parent.UI.Kit)

local T = Kit.Theme
local TOAST_TIME = 3.5

local Notify = {}

local container: Frame

function Notify.Show(message: string, kind: string?)
	if not container then
		return
	end
	local stripe = if kind == "success" then T.Success elseif kind == "error" then T.Error else T.Accent

	local toast = Kit.new("Frame", {
		BackgroundColor3 = T.Panel,
		BackgroundTransparency = 0.05,
		Size = UDim2.fromOffset(340, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = -math.floor(os.clock() * 1000),
		Parent = container,
	}, {
		Kit.corner(10),
		Kit.new("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 16),
			PaddingRight = UDim.new(0, 12),
		}),
		Kit.new("UIStroke", { Color = stripe, Thickness = 1.5 }),
		Kit.label(message, { TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center }),
	})

	task.delay(TOAST_TIME, function()
		local tween = TweenService:Create(toast, TweenInfo.new(0.3), { BackgroundTransparency = 1 })
		for _, d in toast:GetDescendants() do
			if d:IsA("TextLabel") then
				TweenService:Create(d, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
			elseif d:IsA("UIStroke") then
				TweenService:Create(d, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			end
		end
		tween:Play()
		tween.Completed:Wait()
		toast:Destroy()
	end)
end

-- Invoke a server action (see Shared/Net) and toast the result.
function Notify.Request(name: string, ...: any): boolean
	local ok, success, message = pcall(function(...)
		return Net.Function(name):InvokeServer(...)
	end, ...)
	if not ok then
		Notify.Show("Connection hiccup, try again.", "error")
		return false
	end
	if message then
		Notify.Show(message, if success then "success" else "error")
	end
	return success == true
end

function Notify:Init()
	local gui = Kit.new("ScreenGui", {
		Name = "SunsetNotifications",
		ResetOnSpawn = false,
		DisplayOrder = 20,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	container = Kit.new("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(340, 400),
		Parent = gui,
	}, {
		Kit.new("UIListLayout", {
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
		}),
	})

	Net.Event("Notify").OnClientEvent:Connect(Notify.Show)
end

return Notify
