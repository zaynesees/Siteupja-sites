--[[
	Customization.luau
	Whitelisted character options. The server ONLY accepts ids listed here,
	so players can never inject arbitrary assets.

	AssetId 0 = "none / keep the player's own item".
	TODO: fill in classic Shirt / Pants / hair accessory asset ids from the
	Creator Store (ones you own or that are free to use).
]]

export type Option = { Id: string, Name: string, AssetId: number }
export type SkinTone = { Id: string, Name: string, Color: Color3 }
export type ScaleOption = { Id: string, Name: string, Height: number, Width: number }

local Customization = {
	SkinTones = {
		{ Id = "porcelain", Name = "Porcelain", Color = Color3.fromRGB(255, 224, 196) },
		{ Id = "sand", Name = "Sand", Color = Color3.fromRGB(234, 192, 158) },
		{ Id = "honey", Name = "Honey", Color = Color3.fromRGB(204, 142, 105) },
		{ Id = "bronze", Name = "Bronze", Color = Color3.fromRGB(160, 105, 72) },
		{ Id = "espresso", Name = "Espresso", Color = Color3.fromRGB(105, 64, 40) },
		{ Id = "ebony", Name = "Ebony", Color = Color3.fromRGB(66, 40, 26) },
	} :: { SkinTone },

	Shirts = {
		{ Id = "own", Name = "My Avatar's Shirt", AssetId = 0 },
		{ Id = "white_tee", Name = "White Tee", AssetId = 0 }, -- TODO asset id
		{ Id = "flannel", Name = "Flannel", AssetId = 0 }, -- TODO asset id
		{ Id = "hoodie", Name = "Hoodie", AssetId = 0 }, -- TODO asset id
	} :: { Option },

	Pants = {
		{ Id = "own", Name = "My Avatar's Pants", AssetId = 0 },
		{ Id = "jeans", Name = "Blue Jeans", AssetId = 0 }, -- TODO asset id
		{ Id = "joggers", Name = "Joggers", AssetId = 0 }, -- TODO asset id
	} :: { Option },

	Hair = {
		{ Id = "own", Name = "My Avatar's Hair", AssetId = 0 },
		{ Id = "short", Name = "Short Cut", AssetId = 0 }, -- TODO accessory id
		{ Id = "long", Name = "Long Waves", AssetId = 0 }, -- TODO accessory id
	} :: { Option },

	BodyScales = {
		{ Id = "short", Name = "Short", Height = 0.9, Width = 0.95 },
		{ Id = "average", Name = "Average", Height = 1.0, Width = 1.0 },
		{ Id = "tall", Name = "Tall", Height = 1.1, Width = 1.0 },
	} :: { ScaleOption },

	Default = {
		SkinTone = "sand",
		Shirt = "own",
		Pants = "own",
		Hair = "own",
		BodyScale = "average",
	},
}

-- Map outfit field -> option list, used by both server validation and client UI.
Customization.Fields = {
	SkinTone = Customization.SkinTones,
	Shirt = Customization.Shirts,
	Pants = Customization.Pants,
	Hair = Customization.Hair,
	BodyScale = Customization.BodyScales,
}

function Customization.Find(field: string, id: string): any?
	local list = Customization.Fields[field]
	if not list then
		return nil
	end
	for _, option in list do
		if option.Id == id then
			return option
		end
	end
	return nil
end

return Customization
