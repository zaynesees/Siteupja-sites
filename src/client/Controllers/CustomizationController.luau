--[[
	CustomizationController.luau
	Style panel: cycle through whitelisted options, then save.
	The server validates every choice and applies it to your character.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Customization = require(Shared.Config.Customization)

local Kit = require(script.Parent.Parent.UI.Kit)
local State = require(script.Parent.StateController)
local Menu = require(script.Parent.MenuController)
local Notify = require(script.Parent.NotifyController)

local T = Kit.Theme

-- Display order and labels for each outfit field.
local FIELDS = {
	{ Key = "SkinTone", Label = "Skin tone" },
	{ Key = "Hair", Label = "Hair" },
	{ Key = "Shirt", Label = "Shirt" },
	{ Key = "Pants", Label = "Pants" },
	{ Key = "BodyScale", Label = "Height" },
}

local CustomizationController = {}

local draft: { [string]: string } = {}

local function indexOf(list, id: string): number
	for i, option in list do
		if option.Id == id then
			return i
		end
	end
	return 1
end

local function resetDraft()
	local saved = State.Current and State.Current.Outfit or Customization.Default
	draft = {}
	for _, field in FIELDS do
		draft[field.Key] = saved[field.Key] or Customization.Default[field.Key]
	end
end

local function renderStyle(content: ScrollingFrame, reason: string)
	if reason == "open" or next(draft) == nil then
		resetDraft()
	end

	Kit.label("Pick a look, then hit Save. Clothing marked \"My Avatar's\" keeps your own Roblox outfit.", {
		TextSize = 13,
		TextColor3 = T.Muted,
		LayoutOrder = 0,
	}).Parent = content

	for index, field in FIELDS do
		local options = Customization.Fields[field.Key]
		local current = indexOf(options, draft[field.Key])
		local option = options[current]

		local card = Kit.card(index)
		card.Parent = content
		Kit.header(string.upper(field.Label), 0).Parent = card

		local row = Kit.row(1)
		row.Parent = card

		local function step(delta: number)
			local nextIndex = (current - 1 + delta) % #options + 1
			draft[field.Key] = options[nextIndex].Id
			Menu:Refresh()
		end

		Kit.button("◀", function()
			step(-1)
		end, { Size = UDim2.fromOffset(36, 34), LayoutOrder = 1, Parent = row }, "secondary")

		if option.Color then
			Kit.new("Frame", {
				BackgroundColor3 = option.Color,
				Size = UDim2.fromOffset(26, 26),
				LayoutOrder = 2,
				Parent = row,
			}, { Kit.corner(13) })
		end

		Kit.label(option.Name, {
			Font = T.FontBold,
			TextXAlignment = Enum.TextXAlignment.Center,
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.new(0, 190, 1, 0),
			TextYAlignment = Enum.TextYAlignment.Center,
			LayoutOrder = 3,
			Parent = row,
		})

		Kit.button("▶", function()
			step(1)
		end, { Size = UDim2.fromOffset(36, 34), LayoutOrder = 4, Parent = row }, "secondary")
	end

	local actions = Kit.row(#FIELDS + 1)
	actions.Parent = content
	Kit.button("Save outfit", function()
		Notify.Request("SaveOutfit", draft)
	end, { Size = UDim2.fromOffset(150, 36), LayoutOrder = 1, Parent = actions })
	Kit.button("Undo", function()
		resetDraft()
		Menu:Refresh()
	end, { LayoutOrder = 2, Parent = actions }, "secondary")
end

function CustomizationController:Start()
	Menu:AddPanel({ Id = "Style", Title = "Style", Icon = "👕", Order = 4, Render = renderStyle })
end

return CustomizationController
