--[[
	Kit.luau
	Tiny UI helper library + the Sunset City theme. Everything in the menus is
	built from these so restyling the whole game is a one-file job.
]]

local Kit = {}

Kit.Theme = {
	Background = Color3.fromRGB(26, 20, 36),
	Panel = Color3.fromRGB(38, 30, 52),
	Card = Color3.fromRGB(52, 41, 70),
	Accent = Color3.fromRGB(255, 138, 76), -- sunset orange
	Accent2 = Color3.fromRGB(232, 74, 122), -- dusk pink
	Text = Color3.fromRGB(255, 244, 232),
	Muted = Color3.fromRGB(186, 170, 200),
	Success = Color3.fromRGB(96, 214, 140),
	Error = Color3.fromRGB(255, 96, 96),
	Disabled = Color3.fromRGB(90, 82, 104),
	Font = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
}

local T = Kit.Theme

function Kit.new(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className)
	local parent = nil
	if props then
		for key, value in props do
			if key == "Parent" then
				parent = value
			else
				(instance :: any)[key] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

function Kit.corner(radius: number?): UICorner
	return Kit.new("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

function Kit.padding(px: number): UIPadding
	local p = UDim.new(0, px)
	return Kit.new("UIPadding", { PaddingTop = p, PaddingBottom = p, PaddingLeft = p, PaddingRight = p })
end

function Kit.list(gap: number?, horizontal: boolean?): UIListLayout
	return Kit.new("UIListLayout", {
		Padding = UDim.new(0, gap or 8),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top,
	})
end

function Kit.label(text: string, props: { [string]: any }?): TextLabel
	local base = {
		Text = text,
		BackgroundTransparency = 1,
		TextColor3 = T.Text,
		Font = T.Font,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
	}
	if props then
		for k, v in props do
			base[k] = v
		end
	end
	return Kit.new("TextLabel", base)
end

-- Gradient pill button. `style`: "primary" | "secondary" | "disabled"
function Kit.button(text: string, onClick: (() -> ())?, props: { [string]: any }?, style: string?): TextButton
	local kind = style or "primary"
	local base = {
		Text = text,
		AutoButtonColor = kind ~= "disabled",
		Active = kind ~= "disabled",
		BackgroundColor3 = if kind == "primary" then Color3.new(1, 1, 1) elseif kind == "secondary" then T.Card else T.Disabled,
		TextColor3 = if kind == "primary" then Color3.fromRGB(40, 20, 30) else T.Text,
		Font = T.FontBold,
		TextSize = 15,
		Size = UDim2.fromOffset(120, 34),
	}
	if props then
		for k, v in props do
			base[k] = v
		end
	end

	local children: { Instance } = { Kit.corner(17) }
	if kind == "primary" then
		table.insert(
			children,
			Kit.new("UIGradient", {
				Color = ColorSequence.new(T.Accent, T.Accent2),
				Rotation = 0,
			})
		)
	end

	local button = Kit.new("TextButton", base, children)
	if onClick and kind ~= "disabled" then
		local busy = false
		button.Activated:Connect(function()
			if busy then
				return
			end
			busy = true
			local ok, err = pcall(onClick)
			busy = false
			if not ok then
				warn(`[Kit] Button "{text}" errored: {err}`)
			end
		end)
	end
	return button
end

-- A rounded card with vertical layout; returns the card frame.
function Kit.card(layoutOrder: number?): Frame
	return Kit.new("Frame", {
		BackgroundColor3 = T.Card,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = layoutOrder or 0,
	}, { Kit.corner(12), Kit.padding(12), Kit.list(6) })
end

-- Horizontal row (e.g. info on the left, button on the right).
function Kit.row(layoutOrder: number?): Frame
	return Kit.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 34),
		LayoutOrder = layoutOrder or 0,
	}, { Kit.list(8, true) })
end

function Kit.header(text: string, layoutOrder: number?): TextLabel
	return Kit.label(text, {
		Font = T.FontBold,
		TextSize = 14,
		TextColor3 = T.Accent,
		LayoutOrder = layoutOrder or 0,
	})
end

-- Remove everything except layout/padding objects.
function Kit.clear(container: Instance)
	for _, child in container:GetChildren() do
		if not child:IsA("UIBase") then
			child:Destroy()
		end
	end
end

return Kit
