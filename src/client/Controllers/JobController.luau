--[[
	JobController.luau
	Jobs panel (clock in / out) and hides task prompts for jobs you're not on.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Jobs = require(Shared.Config.Jobs)
local Format = require(Shared.Format)

local Kit = require(script.Parent.Parent.UI.Kit)
local State = require(script.Parent.StateController)
local Menu = require(script.Parent.MenuController)
local Notify = require(script.Parent.NotifyController)

local T = Kit.Theme
local TASK_TAG = "JobTask"

local JobController = {}

local function currentJob(): string?
	return State.Current and State.Current.Job
end

-- Prompt visibility is set locally, so it only affects this player's screen.
local function updatePrompt(taskPart: Instance)
	local prompt = taskPart:FindFirstChild("JobPrompt")
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = taskPart:GetAttribute("JobId") == currentJob()
	end
end

local function updateAllPrompts()
	for _, taskPart in CollectionService:GetTagged(TASK_TAG) do
		updatePrompt(taskPart)
	end
end

local function watchTask(taskPart: Instance)
	updatePrompt(taskPart)
	taskPart.ChildAdded:Connect(function(child)
		if child.Name == "JobPrompt" then
			updatePrompt(taskPart)
		end
	end)
end

local function renderJobs(content: ScrollingFrame)
	local job = currentJob()

	if job and Jobs[job] then
		local onShift = Kit.card(0)
		onShift.Parent = content
		Kit.header("ON SHIFT", 0).Parent = onShift
		Kit.label(`You're working as {Jobs[job].DisplayName}. Find glowing task spots to earn bonuses.`, {
			LayoutOrder = 1,
		}).Parent = onShift
		Kit.button("Clock Out", function()
			Notify.Request("ClockOut")
		end, { LayoutOrder = 2, Parent = onShift }, "secondary")
	end

	for index, entry in Format.Sorted(Jobs) do
		local info = entry.Info
		local card = Kit.card(index)
		card.Parent = content

		Kit.label(info.DisplayName, { Font = T.FontBold, TextSize = 18, LayoutOrder = 1 }).Parent = card
		Kit.label(info.Description, { TextSize = 14, TextColor3 = T.Muted, LayoutOrder = 2 }).Parent = card
		Kit.label(
			`{Format.Money(info.WagePerMinute)}/min  •  {Format.Money(info.TaskPay)} per task`,
			{ TextSize = 14, TextColor3 = T.Success, LayoutOrder = 3 }
		).Parent =
			card

		if job == entry.Id then
			Kit.button("Current job", nil, { LayoutOrder = 4, Parent = card }, "disabled")
		else
			Kit.button("Clock In", function()
				Notify.Request("ClockIn", entry.Id)
			end, { LayoutOrder = 4, Parent = card })
		end
	end
end

function JobController:Start()
	for _, taskPart in CollectionService:GetTagged(TASK_TAG) do
		watchTask(taskPart)
	end
	CollectionService:GetInstanceAddedSignal(TASK_TAG):Connect(watchTask)
	State:Observe(updateAllPrompts)

	Menu:AddPanel({ Id = "Jobs", Title = "Jobs", Icon = "💼", Order = 1, Render = renderJobs })
end

return JobController
