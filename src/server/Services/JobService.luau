--[[
	JobService.luau
	Clock in / out, per-minute wages, and job tasks.

	Map setup: any BasePart tagged "JobTask" with the string attribute
	JobId = "<key from Config/Jobs>" becomes a task. The server gives it a
	ProximityPrompt; only players clocked into that job get paid when they use
	it (the client also hides prompts for other jobs).

	Each job gets a Team so the player list shows who's on duty.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Jobs = require(Shared.Config.Jobs)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local MoneyService = require(script.Parent.MoneyService)
local CustomizationService = require(script.Parent.CustomizationService)

local TASK_TAG = "JobTask"
local WAGE_TICK = 5 -- seconds between wage checks
local CIVILIAN_TEAM = "Citizens"

local JobService = {}

local teams: { [string]: Team } = {}
local secondsOnShift: { [Player]: number } = {}
-- lastTaskUse[player][taskPart] = os.clock()
local lastTaskUse: { [Player]: { [Instance]: number } } = {}

local function getOrCreateTeam(name: string, color: BrickColor, autoAssign: boolean): Team
	local team = Teams:FindFirstChild(name) :: Team?
	if not team then
		local newTeam = Instance.new("Team")
		newTeam.Name = name
		newTeam.TeamColor = color
		newTeam.AutoAssignable = autoAssign
		newTeam.Parent = Teams
		team = newTeam
	end
	return team :: Team
end

local function setJob(player: Player, jobId: string?)
	local session = DataService:GetSession(player)
	if not session then
		return
	end
	session.Job = jobId
	secondsOnShift[player] = if jobId then 0 else nil
	player.Neutral = false
	player.Team = if jobId then teams[jobId] else teams[CIVILIAN_TEAM]
	player:SetAttribute("Job", jobId)
	DataService:Push(player)
	task.spawn(CustomizationService.Apply, CustomizationService, player)
end

function JobService:GetJob(player: Player): string?
	local session = DataService:GetSession(player)
	return session and session.Job
end

local function onTaskTriggered(taskPart: BasePart, player: Player)
	local jobId = taskPart:GetAttribute("JobId")
	local job = type(jobId) == "string" and Jobs[jobId]
	if not job then
		return
	end
	if JobService:GetJob(player) ~= jobId then
		DataService:Notify(player, `Clock in as {job.DisplayName} to do this.`, "error")
		return
	end

	local uses = lastTaskUse[player]
	if not uses then
		uses = {}
		lastTaskUse[player] = uses
	end
	local now = os.clock()
	local last = uses[taskPart]
	if last and now - last < job.TaskCooldown then
		local remaining = math.ceil(job.TaskCooldown - (now - last))
		DataService:Notify(player, `This one's done. Try another, or wait {remaining}s.`, "info")
		return
	end
	uses[taskPart] = now

	local data = DataService:Get(player)
	if data then
		data.Stats.TasksCompleted += 1
	end
	MoneyService:Add(player, job.TaskPay, job.TaskVerb)
end

local function setupTask(instance: Instance)
	if not instance:IsA("BasePart") then
		warn(`[JobService] "{instance:GetFullName()}" is tagged {TASK_TAG} but isn't a BasePart`)
		return
	end
	local jobId = instance:GetAttribute("JobId")
	local job = type(jobId) == "string" and Jobs[jobId]
	if not job then
		warn(`[JobService] "{instance:GetFullName()}" has unknown JobId "{tostring(jobId)}"`)
		return
	end

	local prompt = instance:FindFirstChild("JobPrompt") :: ProximityPrompt?
	if not prompt then
		local newPrompt = Instance.new("ProximityPrompt")
		newPrompt.Name = "JobPrompt"
		newPrompt.ActionText = job.TaskVerb
		newPrompt.ObjectText = job.DisplayName
		newPrompt.HoldDuration = 1.5
		newPrompt.MaxActivationDistance = 10
		newPrompt.RequiresLineOfSight = false
		newPrompt.Parent = instance
		prompt = newPrompt
	end
	(prompt :: ProximityPrompt).Triggered:Connect(function(player)
		onTaskTriggered(instance, player)
	end)
end

function JobService:Init()
	teams[CIVILIAN_TEAM] = getOrCreateTeam(CIVILIAN_TEAM, BrickColor.new("Medium stone grey"), true)
	for jobId, job in Jobs do
		teams[jobId] = getOrCreateTeam(job.DisplayName, BrickColor.new(job.TeamColor), false)
	end

	Net.Handle("ClockIn", function(player, jobId)
		if type(jobId) ~= "string" or not Jobs[jobId] then
			return false, "That job doesn't exist."
		end
		if not DataService:GetSession(player) then
			return false, "Still loading..."
		end
		if JobService:GetJob(player) == jobId then
			return false, "You're already on shift."
		end
		setJob(player, jobId)
		return true, `Clocked in as {Jobs[jobId].DisplayName}. Look for task prompts!`
	end, 1)

	Net.Handle("ClockOut", function(player)
		if not JobService:GetJob(player) then
			return false, "You're not clocked in."
		end
		setJob(player, nil)
		return true, "Clocked out. Nice work!"
	end, 1)
end

function JobService:Start()
	for _, instance in CollectionService:GetTagged(TASK_TAG) do
		setupTask(instance)
	end
	CollectionService:GetInstanceAddedSignal(TASK_TAG):Connect(setupTask)

	local function joinCitizens(player: Player)
		player.Neutral = false
		player.Team = teams[CIVILIAN_TEAM]
	end
	Players.PlayerAdded:Connect(joinCitizens)
	for _, player in Players:GetPlayers() do
		if not JobService:GetJob(player) then
			joinCitizens(player)
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		secondsOnShift[player] = nil
		lastTaskUse[player] = nil
	end)

	-- Wage loop: pays WagePerMinute for every full minute on shift.
	task.spawn(function()
		while true do
			task.wait(WAGE_TICK)
			for player, seconds in secondsOnShift do
				local jobId = JobService:GetJob(player)
				local job = jobId and Jobs[jobId]
				if not job then
					secondsOnShift[player] = nil
					continue
				end
				seconds += WAGE_TICK
				if seconds >= 60 then
					seconds -= 60
					local data = DataService:Get(player)
					if data then
						data.Stats.MinutesWorked += 1
					end
					MoneyService:Add(player, job.WagePerMinute, `{job.DisplayName} paycheck`)
				end
				secondsOnShift[player] = seconds
			end
		end
	end)
end

return JobService
