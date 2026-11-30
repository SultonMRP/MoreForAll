--[[ Scale / alpha on named OneForAllFrame only. ]]

local _, MFA = ...

local hooked
local applying
local watch

local function Main()
	return _G.OneForAllFrame
end

local function Clamp(v, lo, hi, fallback)
	v = tonumber(v)
	if not v then
		v = fallback
	end
	if v < lo then
		v = lo
	end
	if v > hi then
		v = hi
	end
	return v
end

local function ApplyLook()
	if applying then
		return
	end
	if not MFA.TargetReady() then
		return
	end
	local f = Main()
	if type(f) ~= "table" then
		return
	end
	applying = true
	if MFA.Bool("enable") then
		local scale = Clamp(MFA.Get("scale"), 0.6, 1.4, 1)
		local alpha = Clamp(MFA.Get("alpha"), 0.25, 1, 1)
		if f.SetScale then
			pcall(f.SetScale, f, scale)
		end
		if f.SetAlpha then
			pcall(f.SetAlpha, f, alpha)
		end
		if not hooked and f.HookScript then
			if pcall(f.HookScript, f, "OnShow", ApplyLook) then
				hooked = true
			end
		end
	end
	applying = false
end

local function Watch()
	if watch or hooked then
		return
	end
	if Main() then
		ApplyLook()
		return
	end
	watch = CreateFrame("Frame")
	local acc = 0
	watch:SetScript("OnUpdate", function(self, elapsed)
		acc = acc + (elapsed or 0)
		if acc < 0.25 then
			return
		end
		acc = 0
		if Main() then
			self:SetScript("OnUpdate", nil)
			watch = nil
			ApplyLook()
		end
	end)
end

MFA.RegisterApply(function()
	if not MFA.Bool("enable") then
		if watch then
			watch:SetScript("OnUpdate", nil)
			watch = nil
		end
		return
	end
	Watch()
	ApplyLook()
end)
