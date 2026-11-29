--[[
	Houses.luau
	Houses players can buy and place on their plot.

	ModelName: name of a Model inside ServerStorage.HouseModels. Its PrimaryPart
	           (or pivot) should sit at the bottom-centre of the house.
	           If the model is missing, a placeholder box is built instead
	           so you can test before your builds are ready.
	Footprint: size of the placeholder box (studs).
]]

export type HouseInfo = {
	DisplayName: string,
	Price: number,
	ModelName: string,
	Footprint: Vector3,
	Color: Color3,
	LayoutOrder: number,
}

local Houses: { [string]: HouseInfo } = {
	StarterBungalow = {
		DisplayName = "Starter Bungalow",
		Price = 0, -- every player can claim this one for free
		ModelName = "StarterBungalow",
		Footprint = Vector3.new(24, 12, 20),
		Color = Color3.fromRGB(235, 222, 199),
		LayoutOrder = 1,
	},

	SuburbanHome = {
		DisplayName = "Suburban Home",
		Price = 12_000,
		ModelName = "SuburbanHome",
		Footprint = Vector3.new(34, 16, 28),
		Color = Color3.fromRGB(176, 196, 222),
		LayoutOrder = 2,
	},

	ModernVilla = {
		DisplayName = "Modern Villa",
		Price = 55_000,
		ModelName = "ModernVilla",
		Footprint = Vector3.new(44, 20, 36),
		Color = Color3.fromRGB(245, 245, 245),
		LayoutOrder = 3,
	},

	HillsideMansion = {
		DisplayName = "Hillside Mansion",
		Price = 180_000,
		ModelName = "HillsideMansion",
		Footprint = Vector3.new(56, 26, 46),
		Color = Color3.fromRGB(222, 184, 135),
		LayoutOrder = 4,
	},
}

return Houses
