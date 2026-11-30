--[[ Info bar tab:professions — own skills on their tip. Do not edit OneForAll\. ]]

local _, MFA = ...

local tipHooked
local injectingTip
local hookedCells = {}

local function DropKids(f)
	local out = {}
	if type(f) ~= "table" or type(f.GetChildren) ~= "function" then
		return out
	end
	local pack = { pcall(f.GetChildren, f) }
	if not pack[1] then
		return out
	end
	for i = 2, #pack do
		if type(pack[i]) == "table" then
			out[#out + 1] = pack[i]
		end
	end
	return out
end

local function TipOwner(tt)
	if type(tt) ~= "table" or type(tt.GetOwner) ~= "function" then
		return nil
	end
	local ok, o = pcall(tt.GetOwner, tt)
	if ok then
		return o
	end
end

local function Plain(v)
	if v == nil then
		return nil
	end
	if issecretvalue and issecretvalue(v) then
		return nil
	end
	return v
end

local function TipName(tt)
	local name = tt.GetName and select(2, pcall(tt.GetName, tt))
	if type(name) == "string" and name ~= "" then
		return name
	end
	return "GameTooltip"
end

local function TipLineCount(tt)
	if type(tt) ~= "table" or type(tt.NumLines) ~= "function" then
		return 0
	end
	local ok, n = pcall(tt.NumLines, tt)
	return tonumber(ok and Plain(n)) or 0
end

local function MonoFont()
	return "Interface\\AddOns\\" .. (MFA.ADDON or "MoreForAll") .. "\\media\\Arial Monospaced MT Regular.ttf", 12, ""
end

local function StyleOurLine(tt, i)
	local base = TipName(tt)
	local left, right = _G[base .. "TextLeft" .. i], _G[base .. "TextRight" .. i]
	local path, size, flags = MonoFont()
	if type(left) == "table" then
		if left.SetFont then
			pcall(left.SetFont, left, path, size, flags)
		end
		if left.SetJustifyH then
			pcall(left.SetJustifyH, left, "LEFT")
		end
	end
	if type(right) == "table" then
		if right.SetFont then
			pcall(right.SetFont, right, path, size, flags)
		end
		if right.SetJustifyH then
			pcall(right.SetJustifyH, right, "RIGHT")
		end
	end
end

local function IsSecondaryProf(name)
	local n = string.lower(name)
	return n == "cooking" or n == "fishing" or n == "first aid"
end

local function RogueExtraOrder(name)
	local n = string.lower(name)
	if n == "lockpicking" then
		return 1
	end
	if n == "poisons" then
		return 2
	end
end

local function IsRogue()
	if type(UnitClass) ~= "function" then
		return false
	end
	local ok, _, token = pcall(UnitClass, "player")
	token = Plain(ok and token)
	return token == "ROGUE"
end

-- name, isHeader, _, skillRank, _, _, skillMaxRank = GetSkillLineInfo(i)
local function SkillLineRank(target)
	if type(target) ~= "string" or type(GetNumSkillLines) ~= "function" or type(GetSkillLineInfo) ~= "function" then
		return nil
	end
	local okN, n = pcall(GetNumSkillLines)
	n = tonumber(okN and Plain(n))
	if type(n) ~= "number" then
		return nil
	end
	for i = 1, n do
		local pack = { pcall(GetSkillLineInfo, i) }
		if pack[1] then
			local skillName = Plain(pack[2])
			local isHeader = pack[3]
			local skillRank = tonumber(Plain(pack[5]))
			local skillMaxRank = tonumber(Plain(pack[8]))
			if not isHeader and skillName == target then
				return skillRank, skillMaxRank
			end
		end
	end
end

local function OwnProfessions()
	local out, seen = {}, {}
	local function add(name, rank, maxRank, rogueOrder)
		name = Plain(name)
		rank = tonumber(Plain(rank))
		maxRank = tonumber(Plain(maxRank))
		if type(name) ~= "string" or name == "" or seen[name] then
			return
		end
		if not rank then
			return
		end
		if not rogueOrder and RogueExtraOrder(name) then
			return
		end
		seen[name] = true
		out[#out + 1] = {
			name = name,
			rank = rank,
			max = maxRank or rank,
			secondary = not rogueOrder and IsSecondaryProf(name),
			rogue = rogueOrder,
		}
	end
	if GetProfessions and GetProfessionInfo then
		local pack = { pcall(GetProfessions) }
		if pack[1] then
			for i = 2, #pack do
				local idx = Plain(pack[i])
				if type(idx) == "number" then
					local ok, name, _, rank, maxRank = pcall(GetProfessionInfo, idx)
					if ok then
						add(name, rank, maxRank)
					end
				end
			end
		end
	end
	if IsRogue() then
		local lockRank, lockMax = SkillLineRank("Lockpicking")
		if lockRank and lockRank > 0 then
			add("Lockpicking", lockRank, lockMax, 1)
		end
		local poisonRank, poisonMax = SkillLineRank("Poisons")
		if poisonRank and poisonRank > 0 then
			add("Poisons", poisonRank, poisonMax, 2)
		end
	end
	table.sort(out, function(a, b)
		local ar, br = a.rogue or 0, b.rogue or 0
		if (ar > 0) ~= (br > 0) then
			return ar == 0
		end
		if ar > 0 and br > 0 then
			return ar < br
		end
		if a.secondary ~= b.secondary then
			return not a.secondary
		end
		return a.name < b.name
	end)
	return out
end

local function FsColor(fs)
	if type(fs) ~= "table" or type(fs.GetTextColor) ~= "function" then
		return 1, 1, 1
	end
	local ok, r, g, b = pcall(fs.GetTextColor, fs)
	if not ok then
		return 1, 1, 1
	end
	r, g, b = Plain(r), Plain(g), Plain(b)
	return tonumber(r) or 1, tonumber(g) or 1, tonumber(b) or 1
end

local function SnapshotTip(tt)
	local n = TipLineCount(tt)
	local base = TipName(tt)
	local rows = {}
	for i = 1, n do
		local left, right = _G[base .. "TextLeft" .. i], _G[base .. "TextRight" .. i]
		local lt, rt
		if type(left) == "table" and left.GetText then
			local ok, t = pcall(left.GetText, left)
			lt = Plain(ok and t)
		end
		if type(right) == "table" and right.GetText then
			local ok, t = pcall(right.GetText, right)
			rt = Plain(ok and t)
		end
		local lr, lg, lb = FsColor(left)
		local rr, rg, rb = FsColor(right)
		rows[i] = { left = lt, right = rt, lr = lr, lg = lg, lb = lb, rr = rr, rg = rg, rb = rb }
	end
	return rows
end

local function AlreadyHasSkills(tt)
	local n = TipLineCount(tt)
	local base = TipName(tt)
	for i = 1, n do
		local right = _G[base .. "TextRight" .. i]
		if type(right) == "table" and right.GetText then
			local ok, t = pcall(right.GetText, right)
			t = Plain(ok and t)
			if type(t) == "string" and t:find("^%d+/%d+$") then
				return true
			end
		end
	end
	return false
end

local function WriteSkillRows(tt, list)
	local first = TipLineCount(tt) + 1
	if #list == 0 then
		if tt.AddLine then
			pcall(tt.AddLine, tt, "No professions found", 0.6, 0.6, 0.6)
		end
		return first, TipLineCount(tt)
	end
	for i = 1, #list do
		local p = list[i]
		local levels = tostring(p.rank) .. "/" .. tostring(p.max)
		if tt.AddDoubleLine then
			local lr, lg, lb, rr, rg, rb = 1, 1, 1, 0.4, 1, 0.4
			if p.rogue then
				lr, lg, lb, rr, rg, rb = 0.55, 1, 0.55, 0.55, 1, 0.55
			end
			pcall(tt.AddDoubleLine, tt, p.name, levels, lr, lg, lb, rr, rg, rb)
		elseif tt.AddLine then
			local r, g, b = 1, 1, 1
			if p.rogue then
				r, g, b = 0.55, 1, 0.55
			end
			pcall(tt.AddLine, tt, p.name .. "  " .. levels, r, g, b)
		end
	end
	return first, TipLineCount(tt)
end

local function ReplayRow(tt, row)
	if not row or type(row.left) ~= "string" then
		return
	end
	if type(row.right) == "string" and row.right ~= "" and tt.AddDoubleLine then
		pcall(tt.AddDoubleLine, tt, row.left, row.right, row.lr, row.lg, row.lb, row.rr, row.rg, row.rb)
	elseif tt.AddLine then
		pcall(tt.AddLine, tt, row.left, row.lr, row.lg, row.lb)
	end
end

local function AddProfessionsSkills(tt)
	if injectingTip then
		return
	end
	if not MFA.Bool("professionsTip") then
		return
	end
	if tt ~= GameTooltip then
		return
	end
	local owner = TipOwner(tt)
	if type(owner) ~= "table" or owner.key ~= "tab:professions" then
		return
	end
	if AlreadyHasSkills(tt) then
		return
	end
	local list = OwnProfessions()
	local snap = SnapshotTip(tt)
	injectingTip = true
	if #snap >= 1 and tt.ClearLines then
		pcall(tt.ClearLines, tt)
		ReplayRow(tt, snap[1])
		local a, b = WriteSkillRows(tt, list)
		for i = a, b do
			StyleOurLine(tt, i)
		end
		for i = 2, #snap do
			ReplayRow(tt, snap[i])
		end
	else
		local a, b = WriteSkillRows(tt, list)
		for i = a, b do
			StyleOurLine(tt, i)
		end
	end
	if tt.Show then
		pcall(tt.Show, tt)
	end
	injectingTip = false
end

local function HookProfessionsCells()
	local bar = _G.OneForAllInfoBar
	if type(bar) ~= "table" then
		return
	end
	local kids = DropKids(bar)
	for i = 1, #kids do
		local c = kids[i]
		if type(c) == "table" and c.key ~= nil and not hookedCells[c] and c.HookScript then
			if pcall(c.HookScript, c, "OnEnter", function(self)
				if self.key == "tab:professions" then
					AddProfessionsSkills(GameTooltip)
				end
			end) then
				hookedCells[c] = true
			end
		end
	end
end

MFA.RegisterApply(function()
	if not tipHooked and GameTooltip and hooksecurefunc then
		pcall(hooksecurefunc, GameTooltip, "Show", AddProfessionsSkills)
		tipHooked = true
	end
	HookProfessionsCells()
end)
