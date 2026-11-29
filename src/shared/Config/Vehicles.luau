--[[
	Vehicles.luau
	The Sunset City dealership.

	ModelName: name of a Model inside ServerStorage.VehicleModels. The model must
	           contain a VehicleSeat and have its PrimaryPart set. Any chassis
	           works (your own, or a free chassis kit from the Creator Store).
	           If it's missing, a placeholder is spawned so you can test.
]]

export type VehicleInfo = {
	DisplayName: string,
	Price: number,
	ModelName: string,
	Category: string,
	Color: Color3,
	LayoutOrder: number,
}

local Vehicles: { [string]: VehicleInfo } = {
	Hatchback = {
		DisplayName = "City Hatchback",
		Price = 0, -- starter car (see Economy.StarterVehicle)
		ModelName = "Hatchback",
		Category = "Compact",
		Color = Color3.fromRGB(220, 80, 70),
		LayoutOrder = 1,
	},

	Sedan = {
		DisplayName = "Family Sedan",
		Price = 6_500,
		ModelName = "Sedan",
		Category = "Sedan",
		Color = Color3.fromRGB(70, 110, 180),
		LayoutOrder = 2,
	},

	Pickup = {
		DisplayName = "Ranch Pickup",
		Price = 14_000,
		ModelName = "Pickup",
		Category = "Truck",
		Color = Color3.fromRGB(90, 90, 90),
		LayoutOrder = 3,
	},

	SportsCoupe = {
		DisplayName = "Sunset GT Coupe",
		Price = 48_000,
		ModelName = "SportsCoupe",
		Category = "Sports",
		Color = Color3.fromRGB(255, 140, 40),
		LayoutOrder = 4,
	},
}

return Vehicles
