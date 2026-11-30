--[[ MoreForAll — sidecar for OneForAll. Do not edit OneForAll\. ]]

local ADDON, MFA = ...
_G.MoreForAll = MFA

MFA.ADDON = ADDON
MFA.TARGET = "OneForAll"

local DEFAULTS = {
	enable = false,
	scale = 1,
	alpha = 1,
	professionsTip = true,
}

local applyList = {}

function MFA.Print(msg)
	print("|cffc9a227MoreForAll|r: " .. tostring(msg))
end

function MFA.IsAddonLoaded(name)
	if type(name) ~= "string" or name == "" then
		return false
	end
	if C_AddOns and C_AddOns.IsAddOnLoaded then
		local ok, v = pcall(C_AddOns.IsAddOnLoaded, name)
		if ok then
			return v and true or false
		end
	end
	if IsAddOnLoaded then
		local ok, v = pcall(IsAddOnLoaded, name)
		if ok then
			return v and true or false
		end
	end
	return false
end

function MFA.AddonIdleLabel(name)
	if type(name) ~= "string" or name == "" then
		return nil
	end
	if MFA.IsAddonLoaded(name) then
		return nil
	end
	local pack
	if C_AddOns and C_AddOns.GetAddOnInfo then
		pack = { pcall(C_AddOns.GetAddOnInfo, name) }
	elseif GetAddOnInfo then
		pack = { pcall(GetAddOnInfo, name) }
	end
	local reason = ""
	if type(pack) == "table" and pack[1] then
		for i = 2, #pack do
			local v = pack[i]
			if type(v) == "string" then
				local u = v:upper()
				if u == "MISSING" or u == "DISABLED" or u == "INTERFACE_VERSION" or u == "INSECURE" or u == "DEMAND_LOADED" then
					reason = u
					break
				end
			end
		end
	end
	if reason == "MISSING" then
		return "not installed"
	end
	if reason == "DISABLED" then
		return "disabled"
	end
	return "not running"
end

function MFA.TargetReady()
	return MFA.IsAddonLoaded(MFA.TARGET)
end

function MFA.EnsureDB()
	MoreForAllDB = MoreForAllDB or {}
	local db = MoreForAllDB
	for k, v in pairs(DEFAULTS) do
		if db[k] == nil then
			db[k] = v
		end
	end
	return db
end

function MFA.Get(key)
	local db = MFA.EnsureDB()
	local v = db[key]
	if v == nil then
		return DEFAULTS[key]
	end
	return v
end

function MFA.Set(key, value)
	local db = MFA.EnsureDB()
	db[key] = value
	MFA.ApplyAll()
end

function MFA.Bool(key)
	return MFA.Get(key) and true or false
end

function MFA.WindowEnabled()
	return MFA.TargetReady() and MFA.Bool("enable")
end

function MFA.RegisterApply(fn)
	if type(fn) == "function" then
		applyList[#applyList + 1] = fn
	end
end

function MFA.ApplyAll()
	if not MFA.TargetReady() then
		return
	end
	for i = 1, #applyList do
		pcall(applyList[i])
	end
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(_, event, name)
	if event == "ADDON_LOADED" then
		if name == ADDON then
			MFA.EnsureDB()
			if MFA.BuildOptions then
				MFA.BuildOptions()
			end
			MFA.ApplyAll()
		elseif name == MFA.TARGET then
			MFA.ApplyAll()
		end
		return
	end
	if event == "PLAYER_LOGIN" then
		MFA.ApplyAll()
	end
end)

SLASH_MOREFORALL1 = "/moreforall"
SLASH_MOREFORALL2 = "/mfa"
SlashCmdList.MOREFORALL = function()
	if MFA.OpenOptions then
		MFA.OpenOptions()
	end
end
