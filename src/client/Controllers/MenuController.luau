--[[
	MenuController.luau
	Sidebar of tabs + one shared window. Feature controllers register panels:

	  Menu:AddPanel({
	      Id = "Jobs", Title = "Jobs", Icon = "💼", Order = 1,
	      Render = function(content: ScrollingFrame, reason: "open" | "state") ... end,
	  })

	Render is called with reason "open" when the panel opens, "state" when the
	server sends new state, and "refresh" on Menu:Refresh(). Reset local drafts
	only on "open".
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Kit = require(script.Parent.Parent.UI.Kit)
local State = require(script.Parent.StateController)

local T = Kit.Theme

export type Panel = {
	Id: string,
	Title: string,
	Icon: string,
	Order: number,
	Render: (ScrollingFrame, string) -> (),
}

local Menu = {}

local panels: { [string]: Panel } = {}
local tabButtons: { [string]: TextButton } = {}
local openId: string? = nil

local screen: ScreenGui
local sidebar: Frame
local window: Frame
local titleLabel: TextLabel
local content: ScrollingFrame

local function render(reason: string)
	if not openId then
		return
	end
	local panel = panels[openId]
	local scroll = content.CanvasPosition
	Kit.clear(content)
	local ok, err = pcall(panel.Render, content, reason)
	if not ok then
		warn(`[Menu] {panel.Id} render failed: {err}`)
	end
	if reason ~= "open" then
		content.CanvasPosition = scroll
	end
end

local function styleTabs()
	for id, button in tabButtons do
		local stroke = button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = if id == openId then 0 else 1
		end
	end
end

function Menu:Open(id: string)
	if not panels[id] then
		return
	end
	openId = id
	titleLabel.Text = `{panels[id].Icon}  {panels[id].Title}`
	window.Visible = true
	content.CanvasPosition = Vector2.zero
	styleTabs()
	render("open")
end

-- Re-render the open panel without resetting it (keeps drafts + scroll).
function Menu:Refresh()
	render("refresh")
end

function Menu:Close()
	openId = nil
	window.Visible = false
	styleTabs()
end

function Menu:Toggle(id: string)
	if openId == id then
		self:Close()
	else
		self:Open(id)
	end
end

function Menu:AddPanel(panel: Panel)
	panels[panel.Id] = panel

	local button = Kit.new("TextButton", {
		Name = panel.Id,
		Text = `{panel.Icon}\n{panel.Title}`,
		TextColor3 = T.Text,
		Font = T.FontBold,
		TextSize = 12,
		BackgroundColor3 = T.Panel,
		BackgroundTransparency = 0.1,
		Size = UDim2.fromOffset(68, 58),
		LayoutOrder = panel.Order,
		Parent = sidebar,
	}, {
		Kit.corner(12),
		Kit.new("UIStroke", { Color = T.Accent, Thickness = 2, Transparency = 1 }),
	})
	button.Activated:Connect(function()
		Menu:Toggle(panel.Id)
	end)
	tabButtons[panel.Id] = button
end

function Menu:Init()
	screen = Kit.new("ScreenGui", {
		Name = "SunsetMenu",
		ResetOnSpawn = false,
		DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})

	-- Scale down a bit on small (phone) screens.
	local uiScale = Kit.new("UIScale", { Parent = screen })
	local function rescale()
		local camera = workspace.CurrentCamera
		local height = camera and camera.ViewportSize.Y or 720
		uiScale.Scale = math.clamp(height / 720, 0.65, 1)
	end
	rescale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	end

	sidebar = Kit.new("Frame", {
		Name = "Sidebar",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(68, 400),
		Parent = screen,
	}, {
		Kit.new("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	window = Kit.new("Frame", {
		Name = "Window",
		BackgroundColor3 = T.Background,
		BackgroundTransparency = 0.04,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 92, 0.5, 0),
		Size = UDim2.fromOffset(420, 480),
		Visible = false,
		Parent = screen,
	}, { Kit.corner(16), Kit.new("UIStroke", { Color = T.Card, Thickness = 1.5 }) })

	local titleBar = Kit.new("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 48),
		Parent = window,
	}, { Kit.padding(12) })

	titleLabel = Kit.label("", {
		Font = T.FontBold,
		TextSize = 20,
		AutomaticSize = Enum.AutomaticSize.None,
		Size = UDim2.new(1, -40, 1, 0),
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = titleBar,
	})

	Kit.button("✕", function()
		Menu:Close()
	end, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		Parent = titleBar,
	}, "secondary")

	content = Kit.new("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 1, -48),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = T.Accent,
		Parent = window,
	}, {
		Kit.list(10),
		Kit.new("UIPadding", {
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 16),
			PaddingBottom = UDim.new(0, 12),
		}),
	})

	-- Keyboard shortcut: M closes the open menu.
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.M and openId then
			Menu:Close()
		end
	end)
end

function Menu:Start()
	State:Observe(function()
		render("state")
	end)
end

return Menu
