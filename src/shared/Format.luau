--[[
	Format.luau
	Small display helpers shared by server and client.
]]

local Economy = require(script.Parent.Config.Economy)

local Format = {}

-- 1234567 -> "$1,234,567"
function Format.Money(amount: number): string
	local negative = amount < 0
	local digits = tostring(math.floor(math.abs(amount)))
	local withCommas = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if withCommas:sub(1, 1) == "," then
		withCommas = withCommas:sub(2)
	end
	return (if negative then "-" else "") .. Economy.CurrencySymbol .. withCommas
end

-- Returns config entries as an array sorted by LayoutOrder, each with an `Id` field.
function Format.Sorted<T>(dict: { [string]: T }): { { Id: string, Info: T } }
	local list = {}
	for id, info in dict do
		table.insert(list, { Id = id, Info = info })
	end
	table.sort(list, function(a, b)
		local ao = (a.Info :: any).LayoutOrder or 0
		local bo = (b.Info :: any).LayoutOrder or 0
		if ao == bo then
			return a.Id < b.Id
		end
		return ao < bo
	end)
	return list
end

return Format
