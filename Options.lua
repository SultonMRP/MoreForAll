--[[ Esc → Options → AddOns → MoreForAll. Split: window | tooltip. ]]

local _, MFA = ...

local category
local panel
local INSET_X = 16
local GAP_TITLE = -12
local GAP_ROW = -6
local sliderSeq = 0

local GROUPS = {
	{
		id = "window",
		title = "Main window modification",
		blurb = "Scales and Alpha modification of OneForAll main window",
		opts = {
			{
				key = "enable",
				label = "Enable",
				tooltip = "Apply scale and transparency to OneForAllFrame. Off = their stock window. Default off. Does not edit OneForAll.",
			},
			{
				key = "scale",
				type = "slider",
				label = "scale",
				tooltip = "Size of OneForAllFrame. 100% is stock. Their corner grip can still drag; this slider re-applies when the window shows.",
				min = 0.6,
				max = 1.4,
				step = 0.05,
			},
			{
				key = "alpha",
				type = "slider",
				label = "transparency",
				tooltip = "Window alpha on OneForAllFrame (whole window, not only their Settings background fade). 100% is fully opaque.",
				min = 0.25,
				max = 1,
				step = 0.05,
			},
		},
	},
	{
		id = "tooltip",
		title = "Tooltip modification",
		blurb = "Info bar Professions tooltip",
		opts = {
			{
				key = "professionsTip",
				label = "Professions tooltip",
				tooltip = "On the OneForAll Info bar Professions chip, list professions you know as current/max (name left, levels right, mono font on those lines). Off = their stock Click: open tooltip.",
			},
		},
	},
}

local function RefreshPanel(p)
	if type(p) ~= "table" or type(p.checks) ~= "table" then
		return
	end
	for i = 1, #p.checks do
		local w = p.checks[i]
		if w and w.Refresh then
			w:Refresh()
		end
	end
end

local function MakeCheck(parent, label, tooltip, getter, setter)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(26, 26)
	local fs = cb.Text or cb.text
	if not fs then
		fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		cb.Text = fs
	end
	fs:ClearAllPoints()
	fs:SetPoint("LEFT", cb, "RIGHT", 8, 0)
	fs:SetJustifyH("LEFT")
	fs:SetFontObject("GameFontHighlight")
	fs:SetText(label)
	cb:SetHitRectInsets(0, -(fs:GetStringWidth() + 8), 0, 0)
	cb:SetScript("OnClick", function(self)
		setter(self:GetChecked() and true or false)
		RefreshPanel(parent)
	end)
	if tooltip then
		cb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(label, 1, 1, 1)
			GameTooltip:AddLine(tooltip, nil, nil, nil, true)
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", GameTooltip_Hide)
	end
	local blizzardDisable = cb.Disable
	cb.Refresh = function(self)
		local ready = MFA.TargetReady()
		if ready then
			if self.Enable then
				self:Enable()
			end
			if self.Text and self.Text.SetTextColor then
				self.Text:SetTextColor(1, 1, 1)
			end
			self:SetChecked(getter() and true or false)
		else
			if blizzardDisable then
				blizzardDisable(self)
			end
			self:SetChecked(false)
			if self.Text and self.Text.SetTextColor then
				self.Text:SetTextColor(0.5, 0.5, 0.5)
			end
		end
	end
	cb.Disable = function(self)
		if blizzardDisable then
			blizzardDisable(self)
		end
		self:SetChecked(false)
		if self.Text and self.Text.SetTextColor then
			self.Text:SetTextColor(0.5, 0.5, 0.5)
		end
	end
	return cb
end

local function MakeSlider(parent, label, tooltip, minV, maxV, step, getter, setter)
	local wrap = CreateFrame("Frame", nil, parent)
	wrap:SetSize(280, 44)
	sliderSeq = sliderSeq + 1
	local name = "MoreForAllOptSlider" .. sliderSeq
	local s = CreateFrame("Slider", name, wrap, "OptionsSliderTemplate")
	if not s or not s.SetMinMaxValues then
		s = CreateFrame("Slider", name, wrap, "UISliderTemplate")
	end
	s:SetPoint("TOPLEFT", wrap, "TOPLEFT", 0, -16)
	s:SetWidth(220)
	s:SetMinMaxValues(minV, maxV)
	s:SetValueStep(step or 0.05)
	if s.SetObeyStepOnDrag then
		pcall(s.SetObeyStepOnDrag, s, true)
	end
	local title = _G[name .. "Text"] or s.Text
	if not title then
		title = wrap:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		title:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 2)
	end
	title:ClearAllPoints()
	title:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 2)
	title:SetJustifyH("LEFT")
	title:SetText(label)
	local low = _G[name .. "Low"]
	local high = _G[name .. "High"]
	if low then
		low:SetText(string.format("%.0f%%", minV * 100))
	end
	if high then
		high:SetText(string.format("%.0f%%", maxV * 100))
	end
	local val = wrap:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	val:SetPoint("TOP", s, "BOTTOM", 0, 0)
	s:SetScript("OnValueChanged", function(self, value)
		if self._silent then
			return
		end
		setter(value)
		val:SetText(string.format("%.0f%%", value * 100))
	end)
	if tooltip then
		s:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(label, 1, 1, 1)
			GameTooltip:AddLine(tooltip, nil, nil, nil, true)
			GameTooltip:Show()
		end)
		s:SetScript("OnLeave", GameTooltip_Hide)
	end
	wrap.Refresh = function()
		local v = getter()
		if type(v) ~= "number" then
			v = minV
		end
		s._silent = true
		s:SetValue(minV)
		s:SetValue(v)
		s._silent = false
		local thumb = s.Thumb or s.thumb or _G[name .. "Thumb"]
		if thumb and thumb.Show then
			thumb:Show()
		end
		val:SetText(string.format("%.0f%%", v * 100))
		if MFA.TargetReady() then
			if s.Enable then
				s:Enable()
			end
		elseif s.Disable then
			s:Disable()
		end
	end
	wrap.Disable = function()
		s:Disable()
	end
	wrap.Text = title
	wrap:SetScript("OnShow", wrap.Refresh)
	s:SetScript("OnSizeChanged", function()
		wrap.Refresh()
	end)
	wrap.Refresh()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, wrap.Refresh)
	end
	return wrap
end

local function SkinInset(frame)
	if type(frame) ~= "table" or type(frame.SetBackdrop) ~= "function" then
		return
	end
	pcall(frame.SetBackdrop, frame, {
		bgFile = "Interface\\Buttons\\WHITE8X8",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true,
		tileSize = 8,
		edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	if frame.SetBackdropColor then
		pcall(frame.SetBackdropColor, frame, 0, 0, 0, 0.35)
	end
	if frame.SetBackdropBorderColor then
		pcall(frame.SetBackdropBorderColor, frame, 0.4, 0.4, 0.4, 1)
	end
end

local function FillGroup(body, opts, last)
	for i = 1, #opts do
		local opt = opts[i]
		local widget
		if opt.type == "slider" then
			widget = MakeSlider(body, opt.label, opt.tooltip, opt.min, opt.max, opt.step, function()
				return tonumber(MFA.Get(opt.key)) or opt.min
			end, function(v)
				MFA.Set(opt.key, v)
			end)
		else
			widget = MakeCheck(body, opt.label, opt.tooltip, function()
				if not MFA.TargetReady() then
					return false
				end
				return MFA.Bool(opt.key)
			end, function(v)
				MFA.Set(opt.key, v and true or false)
			end)
		end
		local yGap = (last == body.titleFS) and GAP_TITLE or GAP_ROW
		widget:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, yGap)
		panel.checks[#panel.checks + 1] = widget
		last = widget
	end
end

local function FillSplit(host, titleFS)
	local splitName = "MoreForAllOptSplit"
	local split = CreateFrame("Frame", splitName, host)
	split:SetPoint("TOPLEFT", titleFS, "BOTTOMLEFT", 0, -12)
	split:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -16, 16)

	local nav = CreateFrame("Frame", splitName .. "Nav", split, "BackdropTemplate")
	nav:SetPoint("TOPLEFT", split, "TOPLEFT", 0, 0)
	nav:SetPoint("BOTTOMLEFT", split, "BOTTOMLEFT", 0, 0)
	nav:SetWidth(200)
	SkinInset(nav)

	local bodyHost = CreateFrame("Frame", splitName .. "Body", split, "BackdropTemplate")
	bodyHost:SetPoint("TOPLEFT", nav, "TOPRIGHT", 8, 0)
	bodyHost:SetPoint("BOTTOMRIGHT", split, "BOTTOMRIGHT", 0, 0)
	SkinInset(bodyHost)

	local bodies, navBtns = {}, {}

	local function Select(i)
		for n = 1, #GROUPS do
			if bodies[n] then
				bodies[n]:SetShown(n == i)
			end
			local b = navBtns[n]
			if b and b.label then
				if n == i then
					b.label:SetTextColor(1, 1, 1)
					if b.sel then
						b.sel:Show()
					end
				else
					b.label:SetTextColor(1, 0.82, 0)
					if b.sel then
						b.sel:Hide()
					end
				end
			end
		end
	end

	for i = 1, #GROUPS do
		local g = GROUPS[i]
		local btn = CreateFrame("Button", splitName .. "Nav" .. i, nav)
		btn:SetHeight(22)
		if i == 1 then
			btn:SetPoint("TOPLEFT", nav, "TOPLEFT", 6, -8)
		else
			btn:SetPoint("TOPLEFT", navBtns[i - 1], "BOTTOMLEFT", 0, -2)
		end
		btn:SetPoint("RIGHT", nav, "RIGHT", -6, 0)
		local sel = btn:CreateTexture(nil, "BACKGROUND")
		sel:SetAllPoints()
		sel:SetColorTexture(1, 1, 1, 0.12)
		sel:Hide()
		btn.sel = sel
		local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		fs:SetPoint("LEFT", btn, "LEFT", 6, 0)
		fs:SetJustifyH("LEFT")
		fs:SetText(g.title)
		btn.label = fs
		btn:SetScript("OnClick", function()
			Select(i)
		end)
		navBtns[i] = btn

		local body = CreateFrame("Frame", nil, bodyHost)
		body:SetAllPoints()
		body.titleFS = body:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		body.titleFS:SetPoint("TOPLEFT", body, "TOPLEFT", 12, -12)
		body.titleFS:SetPoint("RIGHT", body, "RIGHT", -12, 0)
		body.titleFS:SetJustifyH("LEFT")
		body.titleFS:SetText(g.blurb or g.title)
		FillGroup(body, g.opts, body.titleFS)
		body:Hide()
		bodies[i] = body
	end
	Select(1)
end

function MFA.BuildOptions()
	if panel then
		return
	end
	panel = CreateFrame("Frame")
	panel.name = "MoreForAll"
	panel.checks = {}

	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", INSET_X, -16)
	local idle = MFA.AddonIdleLabel(MFA.TARGET)
	if idle then
		title:SetText("MoreForAll  |cff888888(" .. idle .. ")|r")
	else
		title:SetText("MoreForAll")
	end
	panel.titleFS = title

	FillSplit(panel, title)

	panel:SetScript("OnShow", function(self)
		local idleNow = MFA.AddonIdleLabel(MFA.TARGET)
		if idleNow then
			title:SetText("MoreForAll  |cff888888(" .. idleNow .. ")|r")
		else
			title:SetText("MoreForAll")
		end
		RefreshPanel(self)
	end)
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			RefreshPanel(panel)
		end)
	end

	if Settings and Settings.RegisterCanvasLayoutCategory then
		category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
		Settings.RegisterAddOnCategory(category)
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(panel)
	end
end

function MFA.OpenOptions()
	if not panel then
		MFA.BuildOptions()
	end
	if category and Settings and Settings.OpenToCategory then
		local ok = pcall(Settings.OpenToCategory, category:GetID())
		if ok then
			return
		end
	end
	if InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory(panel)
		InterfaceOptionsFrame_OpenToCategory(panel)
	end
end
