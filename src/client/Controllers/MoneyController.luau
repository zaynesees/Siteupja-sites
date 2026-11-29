--[[
	MoneyController.luau
	The money HUD (top-right) and the Bank panel.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared.Format)
local Jobs = require(Shared.Config.Jobs)

local Kit = require(script.Parent.Parent.UI.Kit)
local State = require(script.Parent.StateController)
local Menu = require(script.Parent.MenuController)
local Notify = require(script.Parent.NotifyController)

local T = Kit.Theme

local MoneyController = {}

local cashLabel: TextLabel
local bankLabel: TextLabel
local jobLabel: TextLabel
local draftAmount = ""

local function buildHud()
	local gui = Kit.new("ScreenGui", {
		Name = "SunsetHud",
		ResetOnSpawn = false,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local hud = Kit.new("Frame", {
		BackgroundColor3 = T.Background,
		BackgroundTransparency = 0.15,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Size = UDim2.fromOffset(190, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = gui,
	}, { Kit.corner(12), Kit.padding(10), Kit.list(2) })

	cashLabel = Kit.label("$0", { Font = T.FontBold, TextSize = 22, TextColor3 = T.Success, LayoutOrder = 1, Parent = hud })
	bankLabel = Kit.label("Bank: $0", { TextSize = 14, TextColor3 = T.Muted, LayoutOrder = 2, Parent = hud })
	jobLabel = Kit.label("Unemployed", { TextSize = 14, TextColor3 = T.Accent, LayoutOrder = 3, Parent = hud })
end

local function updateHud(state)
	cashLabel.Text = Format.Money(state.Cash)
	bankLabel.Text = `Bank: {Format.Money(state.Bank)}`
	local job = state.Job and Jobs[state.Job]
	jobLabel.Text = if job then `On shift: {job.DisplayName}` else "Off duty"
end

local function renderBank(content: ScrollingFrame, reason: string)
	local state = State.Current
	if not state then
		Kit.label("Loading...", { Parent = content })
		return
	end
	if reason == "open" then
		draftAmount = ""
	end

	local balances = Kit.card(1)
	balances.Parent = content
	Kit.header("BALANCES", 0).Parent = balances
	Kit.label(`Cash: {Format.Money(state.Cash)}`, { Font = T.FontBold, TextSize = 18, LayoutOrder = 1 }).Parent = balances
	Kit.label(`Bank: {Format.Money(state.Bank)}`, { Font = T.FontBold, TextSize = 18, LayoutOrder = 2 }).Parent = balances
	Kit.label("Purchases use cash first, then your bank balance.", { TextSize = 13, TextColor3 = T.Muted, LayoutOrder = 3 }).Parent =
		balances

	local transfer = Kit.card(2)
	transfer.Parent = content
	Kit.header("TRANSFER", 0).Parent = transfer

	local input = Kit.new("TextBox", {
		Text = draftAmount,
		PlaceholderText = "Amount",
		ClearTextOnFocus = false,
		BackgroundColor3 = T.Panel,
		TextColor3 = T.Text,
		PlaceholderColor3 = T.Muted,
		Font = T.Font,
		TextSize = 16,
		Size = UDim2.new(1, 0, 0, 36),
		LayoutOrder = 1,
		Parent = transfer,
	}, { Kit.corner(8) })
	input:GetPropertyChangedSignal("Text"):Connect(function()
		local digitsOnly = input.Text:gsub("%D", "")
		if digitsOnly ~= input.Text then
			input.Text = digitsOnly
		end
		draftAmount = digitsOnly
	end)

	local buttons = Kit.row(2)
	buttons.Parent = transfer
	local function send(direction: string)
		local amount = tonumber(draftAmount)
		if not amount then
			Notify.Show("Enter an amount first.", "error")
			return
		end
		if Notify.Request("BankTransfer", direction, amount) then
			draftAmount = ""
		end
	end
	Kit.button("Deposit", function()
		send("Deposit")
	end, { LayoutOrder = 1, Parent = buttons })
	Kit.button("Withdraw", function()
		send("Withdraw")
	end, { LayoutOrder = 2, Parent = buttons }, "secondary")
	Kit.button("All cash", function()
		draftAmount = tostring(state.Cash)
		input.Text = draftAmount
	end, { LayoutOrder = 3, Size = UDim2.fromOffset(100, 34), Parent = buttons }, "secondary")

	local stats = Kit.card(3)
	stats.Parent = content
	Kit.header("CAREER STATS", 0).Parent = stats
	Kit.label(`Total earned: {Format.Money(state.Stats.TotalEarned)}`, { LayoutOrder = 1 }).Parent = stats
	Kit.label(`Tasks completed: {state.Stats.TasksCompleted}`, { LayoutOrder = 2 }).Parent = stats
	Kit.label(`Minutes worked: {state.Stats.MinutesWorked}`, { LayoutOrder = 3 }).Parent = stats
end

function MoneyController:Init()
	buildHud()
end

function MoneyController:Start()
	State:Observe(updateHud)
	Menu:AddPanel({ Id = "Bank", Title = "Bank", Icon = "🏦", Order = 5, Render = renderBank })
end

return MoneyController
