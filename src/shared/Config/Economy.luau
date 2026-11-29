--[[
	Economy.luau
	Global money and save settings. Tweak balance here, not in the services.
]]

local Economy = {
	CurrencySymbol = "$",

	StartingCash = 750,
	StartingBank = 0,

	-- Hard cap so a bug or exploit can't create absurd numbers.
	MaxBalance = 1_000_000_000,

	-- How often (seconds) every loaded profile is saved.
	AutosaveInterval = 120,

	-- Vehicle every new player owns for free.
	StarterVehicle = "Hatchback",
}

return Economy
