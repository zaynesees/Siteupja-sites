--[[
	Jobs.luau
	Every job in Sunset City. Add a job by adding an entry here, then place
	parts in Workspace tagged "JobTask" with the attribute JobId = "<key>".

	WagePerMinute: paid automatically while clocked in.
	TaskPay:       paid each time the player completes a task prompt.
	TaskCooldown:  seconds before the SAME task part pays that player again.
	Uniform:       optional classic Shirt/Pants asset ids (0 = keep own outfit).
]]

export type JobInfo = {
	DisplayName: string,
	Description: string,
	TeamColor: string, -- BrickColor name
	WagePerMinute: number,
	TaskPay: number,
	TaskCooldown: number,
	TaskVerb: string, -- ProximityPrompt action text
	LayoutOrder: number,
	Uniform: { Shirt: number, Pants: number }?,
}

local Jobs: { [string]: JobInfo } = {
	Police = {
		DisplayName = "Police Officer",
		Description = "Patrol Sunset City and respond to calls.",
		TeamColor = "Really blue",
		WagePerMinute = 40,
		TaskPay = 35,
		TaskCooldown = 45,
		TaskVerb = "Respond to call",
		LayoutOrder = 1,
		Uniform = { Shirt = 0, Pants = 0 }, -- TODO: add uniform asset ids
	},

	Paramedic = {
		DisplayName = "Paramedic",
		Description = "Treat patients and keep the city healthy.",
		TeamColor = "Persimmon",
		WagePerMinute = 40,
		TaskPay = 35,
		TaskCooldown = 45,
		TaskVerb = "Treat patient",
		LayoutOrder = 2,
	},

	Firefighter = {
		DisplayName = "Firefighter",
		Description = "Put out fires across the city.",
		TeamColor = "Bright red",
		WagePerMinute = 38,
		TaskPay = 40,
		TaskCooldown = 50,
		TaskVerb = "Extinguish",
		LayoutOrder = 3,
	},

	DinerCook = {
		DisplayName = "Diner Cook",
		Description = "Flip burgers at the Sundown Diner.",
		TeamColor = "Bright yellow",
		WagePerMinute = 25,
		TaskPay = 15,
		TaskCooldown = 10,
		TaskVerb = "Cook order",
		LayoutOrder = 4,
	},

	Mechanic = {
		DisplayName = "Mechanic",
		Description = "Repair cars at the Boulevard Garage.",
		TeamColor = "Dark stone grey",
		WagePerMinute = 30,
		TaskPay = 25,
		TaskCooldown = 20,
		TaskVerb = "Repair",
		LayoutOrder = 5,
	},

	TaxiDriver = {
		DisplayName = "Taxi Driver",
		Description = "Pick up passengers and drive them across town.",
		TeamColor = "New Yeller",
		WagePerMinute = 22,
		TaskPay = 30,
		TaskCooldown = 30,
		TaskVerb = "Pick up passenger",
		LayoutOrder = 6,
	},
}

return Jobs
