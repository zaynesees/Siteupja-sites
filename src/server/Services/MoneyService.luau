--[[
	MoneyService.luau
	The ONLY place that changes Cash/Bank. Other services call:
	  MoneyService:Add(player, amount, reason)      -> pays the player (cash)
	  MoneyService:TrySpend(player, amount, reason) -> true if they could afford it
	  MoneyService:GetCash(player) / :GetBank(player)

	Also handles the bank (deposit / withdraw) and the leaderboard.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Format)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)

local MoneyService = {}

-- Rejects NaN, infinity, negatives, fractions and non-numbers (classic exploit inputs).
function MoneyService.IsValidAmount(amount: any): boolean
	return type(amount) == "number"
		and amount == amount
		and amount > 0
		and amount <= Economy.MaxBalance
		and math.floor(amount) == amount
end

local function updateLeaderstats(player: Player)
	local data = DataService:Get(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	local cash = leaderstats and leaderstats:FindFirstChild("Cash")
	if data and cash then
		(cash :: IntValue).Value = data.Cash
	end
end

local function changed(player: Player)
	updateLeaderstats(player)
	DataService:Push(player)
end

function MoneyService:GetCash(player: Player): number
	local data = DataService:Get(player)
	return if data then data.Cash else 0
end

function MoneyService:GetBank(player: Player): number
	local data = DataService:Get(player)
	return if data then data.Bank else 0
end

function MoneyService:Add(player: Player, amount: number, reason: string?): boolean
	local data = DataService:Get(player)
	if not data or not MoneyService.IsValidAmount(amount) then
		return false
	end
	data.Cash = math.min(data.Cash + amount, Economy.MaxBalance)
	data.Stats.TotalEarned += amount
	changed(player)
	if reason then
		DataService:Notify(player, `+{Format.Money(amount)}  {reason}`, "success")
	end
	return true
end

-- Spends cash first, then bank, like a debit card.
function MoneyService:TrySpend(player: Player, amount: number, _reason: string?): boolean
	local data = DataService:Get(player)
	if not data then
		return false
	end
	if amount == 0 then
		return true
	end
	if not MoneyService.IsValidAmount(amount) then
		return false
	end
	if data.Cash + data.Bank < amount then
		return false
	end

	local fromCash = math.min(data.Cash, amount)
	data.Cash -= fromCash
	data.Bank -= (amount - fromCash)
	changed(player)
	return true
end

local function onProfileLoaded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = leaderstats

	leaderstats.Parent = player
	updateLeaderstats(player)
end

function MoneyService:Init()
	Net.Handle("BankTransfer", function(player, direction, amount)
		local data = DataService:Get(player)
		if not data then
			return false, "Still loading..."
		end
		if direction ~= "Deposit" and direction ~= "Withdraw" then
			return false, "Invalid request."
		end
		if not MoneyService.IsValidAmount(amount) then
			return false, "Enter a whole number above 0."
		end

		if direction == "Deposit" then
			if data.Cash < amount then
				return false, "You don't have that much cash."
			end
			data.Cash -= amount
			data.Bank = math.min(data.Bank + amount, Economy.MaxBalance)
		else
			if data.Bank < amount then
				return false, "Not enough money in the bank."
			end
			data.Bank -= amount
			data.Cash = math.min(data.Cash + amount, Economy.MaxBalance)
		end

		changed(player)
		return true, `{direction == "Deposit" and "Deposited" or "Withdrew"} {Format.Money(amount)}`
	end)
end

function MoneyService:Start()
	DataService.ProfileLoaded.Event:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		if DataService:Get(player) and not player:FindFirstChild("leaderstats") then
			onProfileLoaded(player)
		end
	end
end

return MoneyService
