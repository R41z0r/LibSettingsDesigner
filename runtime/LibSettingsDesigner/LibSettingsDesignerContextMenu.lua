-- LibSettingsDesigner
-- License: https://raw.githubusercontent.com/R41z0r/LibSettingsDesigner/main/LICENSE.md
-- Do not remove this notice from redistributed copies.

-- luacheck: globals DISABLED_FONT_COLOR NORMAL_FONT_COLOR ScrollBarMixin C_Texture CreateFrame GameTooltip GetCursorPosition InCombatLockdown InputUtil MenuInputContext MenuResponse PlaySound SOUNDKIT UIParent UISpecialFrames geterrorhandler

local addonName, addon = ...
addon.LibSettingsDesigner = addon.LibSettingsDesigner or {}

local Menu = {}
addon.LibSettingsDesigner.ContextMenu = Menu

local Description = {}
Description.__index = Description

local function createDescription(kind, text, callback, data, selected)
	return setmetatable({
		kind = kind, text = text, callback = callback, data = data, selected = selected, children = {},
	}, Description)
end

local function add(parent, kind, text, callback, data, selected)
	local description = createDescription(kind, text, callback, data, selected)
	parent.children[#parent.children + 1] = description
	return description
end

function Description:CreateTitle(text, color)
	local title = add(self, "title", text)
	title.color = color
	return title
end

function Description:CreateDivider() return add(self, "divider") end
function Description:CreateSpacer(height)
	local spacer = add(self, "spacer")
	spacer.height = height or 10
	return spacer
end
function Description:CreateButton(text, callback, data) return add(self, "button", text, callback, data) end
function Description:CreateCheckbox(text, selected, callback, data) return add(self, "checkbox", text, callback, data, selected) end
function Description:CreateRadio(text, selected, callback, data) return add(self, "radio", text, callback, data, selected) end
function Description:SetEnabled(enabled) self.enabled = enabled end
function Description:SetTooltip(initializer) self.tooltip = initializer or true end
function Description:SetScrollMode(maxHeight) self.maxHeight = maxHeight end
function Description:SetResponse(response) self.response = response end
function Description:SetRightPadding(padding) self.rightPadding = padding end
function Description:AddInitializer(callback)
	self.initializers = self.initializers or {}
	self.initializers[#self.initializers + 1] = callback
end
function Description:AddResetter(callback)
	self.resetters = self.resetters or {}
	self.resetters[#self.resetters + 1] = callback
end
function Description:SetTag(tag, contextData) self.tag, self.contextData = tag, contextData end
function Description:GetTag() return self.tag end
function Description:GetData() return self.data end
function Description:GetText() return self.text end
function Description:HasElements() return #self.children > 0 end

function Menu.CreateRootMenuDescription() return createDescription("root") end

local minimumWidth = 50 + 20
local widthPadding, topPadding, bottomPadding = 8, 8, 15
local rowHeight = 20
local scrollWidth = 8
local levels = {}
local session
local requestID = 0
local mouseOverPredicate
local render

local function isOver(frame)
	if mouseOverPredicate then return mouseOverPredicate(frame) end
	return frame:IsMouseOver()
end

function Menu.SetMouseOverPredicate(predicate) mouseOverPredicate = predicate end

local function hasVisibleRegion(region)
	return not region or (region.IsVisible and region:IsVisible())
end

local function hideTooltip(row)
	if GameTooltip and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function callExtension(callback, ...)
	local ok, message = pcall(callback, ...)
	if not ok and geterrorhandler then geterrorhandler()(message) end
	return ok
end

local function resetRow(row)
	hideTooltip(row)
	local description = row.description
	if description and description.resetters then
		for _, callback in ipairs(description.resetters) do
			if not callExtension(callback, row, description) then row.retired = true end
		end
	end
end

local function hideLevel(frame)
	frame:Hide()
	for _, row in ipairs(frame.rows) do
		resetRow(row)
		row:Hide()
		row.description, row.enabled = nil, nil
	end
	frame.description, frame.anchorRow = nil, nil
end

local function collapse(depth)
	for index = #levels, depth + 1, -1 do hideLevel(levels[index]) end
end

local function finish(closed)
	if closed ~= session then return end
	session = nil
	closed.pending = nil
	if closed.focusRow then
		closed.focusRow:UnlockHighlight()
		closed.focusRow = nil
	end
	levels[1]:UnregisterEvent("GLOBAL_MOUSE_DOWN")
	if levels[1].gamepad then
		levels[1].gamepad:Hide()
		levels[1]:UnregisterEvent("PLAYER_REGEN_DISABLED")
	end
	collapse(0)
	if closed.closedCallback then
		local callback = closed.closedCallback
		closed.closedCallback = nil
		callback(closed)
	end
end

local Handle = {}
Handle.__index = Handle
function Handle:Close() finish(self) end
function Handle:IsMouseOver()
	if self ~= session then return false end
	for _, frame in ipairs(levels) do
		if frame:IsShown() and isOver(frame) then return true end
	end
	return false
end
function Handle:SetClosedCallback(callback)
	if self == session then self.closedCallback = callback end
end

function Menu.CloseMenus()
	if session then finish(session) end
end

local function playSound(key)
	if PlaySound and SOUNDKIT and SOUNDKIT[key] then PlaySound(SOUNDKIT[key]) end
end

local function menuResponse(value, name)
	return value ~= nil and ((MenuResponse and value == MenuResponse[name]) or value == name)
end

local function rowWidth(row)
	-- Measure the left overhang of the 16-unit arrow on a one-unit reference row.
	local overhang = row.description:HasElements() and 15 or 0
	return math.max(overhang, row.overhang) + row.leftPadding + row.text:GetUnboundedStringWidth() + math.max(20, row.rightPadding)
end

local function setWidth(frame, width)
	width = math.min(math.floor(width + 0.5), UIParent:GetWidth() - 2 * widthPadding - frame.scrollbarSpace)
	frame:SetWidth(width + 2 * widthPadding + frame.scrollbarSpace)
	frame.content:SetWidth(width)
end

local function updateRow(row)
	local description = row.description
	local submenu = description:HasElements()
	local enabled = description.enabled
	if type(enabled) == "function" then enabled = enabled(description) end
	row.enabled = enabled ~= false and (description.callback ~= nil or submenu)
	row.text:SetText(description.text or "")
	if description.color then
		row.text:SetTextColor(description.color:GetRGBA())
	elseif description.kind == "title" then
		row.text:SetTextColor(NORMAL_FONT_COLOR:GetRGBA())
	elseif row.enabled then
		row.text:SetTextColor(1, 1, 1, 1)
	else
		row.text:SetTextColor(DISABLED_FONT_COLOR:GetRGBA())
	end
	row.mark:SetShown(description.selected and not not description.selected(description.data) or false)
	row:GetHighlightTexture():SetAlpha(row.enabled and 1 or (description.callback or submenu) and 0.4 or 0)
	if description.initializers then
		for _, callback in ipairs(description.initializers) do
			if not callExtension(callback, row, description, session) then row.retired = true end
		end
		if row.retired then resetRow(row) end
	end
end

local function refreshLevel(frame)
	local width = minimumWidth
	for _, row in ipairs(frame.rows) do
		if row.description then
			resetRow(row)
			if not row.retired then updateRow(row) end
			if row.retired then
				row.description, row.enabled = nil, nil
				row:Hide()
			else
				width = math.max(width, rowWidth(row))
			end
		end
	end
	setWidth(frame, width)
end

local function openSubmenu(row)
	local frame = row.menu
	local nextLevel = levels[frame.depth + 1]
	if nextLevel and nextLevel:IsShown() and nextLevel.anchorRow == row then return end
	render(row.description, frame.depth + 1, row)
end

local function selectRow(row, button, inputContext)
	local opened = session
	local description, frame = row.description, row.menu
	if not opened or not row.enabled or not description or not hasVisibleRegion(opened.owner) then return end
	opened.pending = nil
	local hasSubmenu = #description.children > 0
	if not description.callback then
		if hasSubmenu then openSubmenu(row) end
		return
	end

	local wasSelected = description.selected and description.selected(description.data)
	playSound(description.kind == "checkbox" and wasSelected and "IG_MAINMENU_OPTION_CHECKBOX_OFF" or "IG_MAINMENU_OPTION_CHECKBOX_ON")
	local response = description.callback(description.data, { buttonName = button, context = inputContext or (MenuInputContext and MenuInputContext.MouseButton) }, opened)
	if session ~= opened then return end
	response = response or description.response
	if menuResponse(response, "Close") then
		if frame.depth == 1 then opened:Close() else collapse(frame.depth - 1) end
	elseif menuResponse(response, "Refresh") or (response == nil and description.kind == "checkbox") then
		for _, shown in ipairs(levels) do
			if shown:IsShown() then refreshLevel(shown) end
		end
	elseif menuResponse(response, "Open") then
		return
	elseif hasSubmenu and response == nil then
		openSubmenu(row)
	else
		opened:Close()
	end
end

local function enterRow(row)
	local description = row.description
	if not session or not description then return end
	if description.tooltip and GameTooltip then
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		if description.tooltip == true then
			GameTooltip:SetText(description.text)
		else
			description.tooltip(GameTooltip, description)
		end
		GameTooltip:Show()
	end
	session.pending = { row = row, elapsed = 0 }
end

-- Follow the same enter/leave events as the highlight. A transient hit-test miss
-- during the delay would otherwise discard the only enter event for this row.
local function leaveRow(row)
	if session and session.pending and session.pending.row == row then session.pending = nil end
	hideTooltip(row)
end

local function update(_, elapsed)
	local opened = session
	if not opened then return end
	if not hasVisibleRegion(opened.owner) then
		opened:Close()
		return
	end
	local pending = opened.pending
	if not pending then return end
	if not pending.row:IsVisible() then
		opened.pending = nil
		return
	end
	pending.elapsed = pending.elapsed + elapsed
	if pending.elapsed < 0.10 then return end
	opened.pending = nil
	local row = pending.row
	if row.enabled and row.description and #row.description.children > 0 then
		openSubmenu(row)
	else
		collapse(row.menu.depth)
	end
end

local function createRow(frame)
	local row = CreateFrame("Button", nil, frame.content)
	row.menu = frame
	row:RegisterForClicks("LeftButtonUp")
	row:SetScript("OnClick", function(self, button) selectRow(self, button) end)
	row:SetScript("OnEnter", enterRow)
	row:SetScript("OnLeave", leaveRow)
	row:SetScript("OnHide", leaveRow)
	row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
	row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.text:SetJustifyH("LEFT")
	row.text:SetWordWrap(false)
	row.fontString = row.text
	row.arrow = row:CreateTexture(nil, "ARTWORK")
	row.arrow:SetPoint("RIGHT")
	row.arrow:SetSize(16, 16)
	row.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
	row.box = row:CreateTexture(nil, "ARTWORK")
	row.box:SetPoint("LEFT", 0, 0)
	row.mark = row:CreateTexture(nil, "OVERLAY")

	row.divider = row:CreateTexture(nil, "ARTWORK")
	row.divider:SetPoint("LEFT")
	row.divider:SetPoint("RIGHT")
	row.divider:SetHeight(13)
	row.divider:SetTexture("Interface\\Common\\UI-TooltipDivider-Transparent")
	return row
end

local function scrollTo(frame, offset)
	offset = math.max(0, math.min(frame.range, offset))
	if frame.slider.SetScrollPercentage then
		frame.slider:SetScrollPercentage(frame.range > 0 and offset / frame.range or 0, true)
	else
		frame.slider:SetValue(offset)
	end
end

local function setFocus(opened, row)
	if opened.focusRow then opened.focusRow:UnlockHighlight() end
	opened.focusRow = row
	if not row then return end
	local frame = row.menu
	if frame.slider:IsShown() then
		local value = frame.scroll:GetVerticalScroll()
		local height = frame.scroll:GetHeight()
		if row.offset < value then
			scrollTo(frame, row.offset)
		elseif row.offset + row:GetHeight() > value + height then
			scrollTo(frame, row.offset + row:GetHeight() - height)
		end
	end
	row:LockHighlight()
end

local function moveFocus(opened, frame, step)
	local count = #frame.description.children
	local start = step < 0 and 1 or 0
	if opened.focusRow and opened.focusRow.menu == frame then
		start = opened.focusRow.index
	elseif frame.selectedRow and frame.selectedRow.enabled then
		setFocus(opened, frame.selectedRow)
		return
	end
	for offset = 1, count do
		local index = (start - 1 + step * offset) % count + 1
		local row = frame.rows[index]
		if row.enabled then
			setFocus(opened, row)
			return
		end
	end
	setFocus(opened, nil)
end

local function onGamePadButton(_, button)
	local opened = session
	if not opened then return end
	local depth = #levels
	while depth > 1 and not levels[depth]:IsShown() do depth = depth - 1 end
	local frame = levels[depth]
	local row = opened.focusRow
	if button == "PADDUP" or button == "PADDDOWN" then
		moveFocus(opened, frame, button == "PADDUP" and -1 or 1)
	elseif button == "PADDRIGHT" or button == "PAD1" then
		if not row or row.menu ~= frame or not row.enabled then
			moveFocus(opened, frame, 1)
		elseif row.description:HasElements() and (button == "PADDRIGHT" or not row.description.callback) then
			openSubmenu(row)
			moveFocus(opened, levels[depth + 1], 1)
		elseif button == "PAD1" then
			selectRow(row, button, MenuInputContext and MenuInputContext.None)
		end
	elseif button == "PADDLEFT" or button == "PAD2" then
		if depth > 1 then
			local parentRow = frame.anchorRow
			collapse(depth - 1)
			setFocus(opened, parentRow)
		elseif button == "PAD2" then
			opened:Close()
		end
	end
end

local function enableGamePad(frame)
	if not (InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()) then return end
	if InCombatLockdown and InCombatLockdown() then return end
	if not frame.gamepad and frame.EnableGamePadButton then
		local input = CreateFrame("Frame", nil, frame)
		input:SetScript("OnGamePadButtonDown", onGamePadButton)
		input:EnableGamePadButton(true)
		frame.gamepad = input
	end
	if frame.gamepad then
		frame.gamepad:Show()
		frame:RegisterEvent("PLAYER_REGEN_DISABLED")
		moveFocus(session, frame, 1)
	end
end

local function setAtlas(texture, atlas, useSize)
	if not (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)) then return false end
	texture:SetAtlas(atlas, useSize)
	return true
end

local function createLevel(depth)
	local name = depth == 1 and addonName .. "LibSettingsDesignerContextMenu" or nil
	local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
	frame:Hide()
	frame.depth, frame.rows = depth, {}
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetFrameLevel(40 + depth * 5)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	local background = frame:CreateTexture(nil, "BACKGROUND")
	local hasNativeBackground = setAtlas(background, "common-dropdown-bg") or setAtlas(background, "common-dropdown-classic-bg")
	if hasNativeBackground then
		background:SetPoint("TOPLEFT", -10, 3)
		background:SetPoint("BOTTOMRIGHT", 10, -3)
		background:SetAlpha(0.925)
	else
		frame:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8x8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 14,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		frame:SetBackdropColor(0.038, 0.044, 0.058, 0.98)
		frame:SetBackdropBorderColor(0.54, 0.53, 0.48, 1)
	end

	local scroll = CreateFrame("ScrollFrame", nil, frame)
	frame.scroll = scroll
	local content = CreateFrame("Frame", nil, scroll)
	frame.content = content
	scroll:SetScrollChild(content)

	-- A standalone scrollbar keeps the menu and its rows out of the shared menu pool.
	local function onScroll(offset)
		scroll:SetVerticalScroll(offset)
		collapse(depth)
	end
	local slider
	if ScrollBarMixin and ScrollBarMixin.Event and ScrollBarMixin.Event.OnScroll then
		slider = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
		slider:RegisterCallback(ScrollBarMixin.Event.OnScroll, function(_, percentage)
			onScroll(percentage * (frame.range or 0))
		end, frame)
	else
		slider = CreateFrame("Slider", nil, frame)
		slider:SetOrientation("VERTICAL")
		slider:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
		slider:GetThumbTexture():SetSize(scrollWidth, 20)
		slider:SetScript("OnValueChanged", function(_, value) onScroll(value) end)
	end
	frame.slider = slider
	slider:SetWidth(scrollWidth)
	slider:SetPoint("TOPRIGHT", -widthPadding, -topPadding)
	slider:SetPoint("BOTTOMRIGHT", -widthPadding, bottomPadding)
	frame:SetScript("OnMouseWheel", function(_, delta)
		if slider:IsShown() then scrollTo(frame, scroll:GetVerticalScroll() - delta * rowHeight * 3) end
	end)
	if depth == 1 then
		frame:SetScript("OnEvent", function(self, event, button)
			if event == "PLAYER_REGEN_DISABLED" then
				self.gamepad:Hide()
				self:UnregisterEvent(event)
				if session and session.focusRow then setFocus(session, nil) end
			elseif session and (button == "LeftButton" or button == "RightButton") and not session:IsMouseOver() then
				session:Close()
			end
		end)
		frame:SetScript("OnUpdate", update)
		frame:SetScript("OnHide", function()
			if session then session:Close() end
		end)
		table.insert(UISpecialFrames, name)
	end
	return frame
end

local function setupRow(row, description, y)
	local kind = description.kind
	local selection = kind == "checkbox" or kind == "radio"
	local submenu = #description.children > 0
	row.description = description
	row.offset = y
	local x = 0
	row.rightPadding = math.max(description.rightPadding or 0, submenu and 19 or 2)
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", row.menu.content, "TOPLEFT", 0, -y)
	row:SetPoint("TOPRIGHT", row.menu.content, "TOPRIGHT", 0, -y)
	row:SetHeight(description.height or (kind == "divider" and 13 or rowHeight))
	row.arrow:SetShown(submenu)
	row.box:SetShown(selection)
	if selection then
		local check = kind == "checkbox"
		row.box:ClearAllPoints()
		row.mark:ClearAllPoints()
		row.box:SetPoint("LEFT", check and 0 or -3, 0)
		row.box:SetSize(19, 19)
		row.box:SetTexCoord(0, 1, 0, 1)
		row.mark:SetTexCoord(0, 1, 0, 1)
		if not setAtlas(row.box, check and "common-dropdown-ticksquare" or "common-dropdown-tickradial", true) then
			row.box:SetTexture(check and "Interface\\Buttons\\UI-CheckBox-Up" or "Interface\\Buttons\\UI-RadioButton")
			if not check then row.box:SetTexCoord(0, 0.25, 0, 1) end
		end
		if not setAtlas(row.mark, check and "common-dropdown-icon-checkmark-yellow" or "common-dropdown-icon-radialtick-yellow", true) then
			row.mark:SetAllPoints(row.box)
			row.mark:SetTexture(check and "Interface\\Buttons\\UI-CheckBox-Check" or "Interface\\Buttons\\UI-RadioButton")
			if not check then row.mark:SetTexCoord(0.25, 0.5, 0, 1) end
		elseif check then
			row.mark:SetPoint("CENTER", row.box, "CENTER", 2, 1)
		else
			row.mark:SetPoint("TOPLEFT", row.box, "TOPLEFT")
		end
		x = row.box:GetWidth() + (check and 7 or -2)
	end
	row.leftPadding = x
	row.overhang = kind == "radio" and 3 or 0
	row.text:ClearAllPoints()
	row.text:SetPoint("LEFT", x, kind == "checkbox" and 1 or 0)
	row.text:SetPoint("RIGHT", -row.rightPadding, kind == "checkbox" and 1 or 0)
	row.divider:SetShown(kind == "divider")
	row:EnableMouse(true)
	updateRow(row)
	if row.retired then
		row.description, row.enabled = nil, nil
		row:Hide()
	else
		row:Show()
	end
	return row:GetHeight(), rowWidth(row)
end

local function position(frame, anchor)
	frame:ClearAllPoints()
	if frame.anchorRow then
		local row = frame.anchorRow
		if (row.menu:GetRight() or 0) + frame:GetWidth() > UIParent:GetWidth() then
			frame:SetPoint("TOPRIGHT", row, "TOPLEFT", -widthPadding, topPadding)
		else
			frame:SetPoint("TOPLEFT", row, "TOPRIGHT", widthPadding + row.menu.scrollbarSpace, topPadding)
		end
	elseif anchor then
		anchor:SetPoint(frame)
	else
		local x, y = GetCursorPosition()
		local scale = UIParent:GetEffectiveScale()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
	end
end

render = function(description, depth, anchorRow, anchor)
	collapse(depth)
	local frame = levels[depth]
	if not frame then
		frame = createLevel(depth)
		levels[depth] = frame
	end
	frame.description, frame.anchorRow = description, anchorRow
	frame.selectedRow = nil
	local y, width = 0, minimumWidth
	for index, entry in ipairs(description.children) do
		local row = frame.rows[index]
		if row then resetRow(row) end
		if not row or row.retired then
			if row then row:Hide() end
			row = createRow(frame)
			frame.rows[index] = row
		end
		row.index = index
		local height, measuredWidth = setupRow(row, entry, y)
		if not frame.selectedRow and entry.kind == "radio" and not row.retired and row.mark:IsShown() then
			frame.selectedRow = row
		end
		y, width = y + height, math.max(width, measuredWidth)
	end
	for index = #description.children + 1, #frame.rows do
		local row = frame.rows[index]
		resetRow(row)
		row:Hide()
		row.description = nil
	end
	local height = math.min(y, description.maxHeight or y, UIParent:GetHeight() - topPadding - bottomPadding)
	height = math.max(1, height)
	local overflow = y > height
	frame.scrollbarSpace = overflow and (scrollWidth + 10) or 0
	frame:SetHeight(height + topPadding + bottomPadding)
	frame.content:SetHeight(y)
	setWidth(frame, width)
	frame.scroll:ClearAllPoints()
	frame.scroll:SetPoint("TOPLEFT", widthPadding, -topPadding)
	frame.scroll:SetPoint("BOTTOMRIGHT", -widthPadding - frame.scrollbarSpace, bottomPadding)
	frame.range = math.max(0, y - height)
	if frame.slider.SetScrollPercentage then
		if overflow then frame.slider:Init(height / y, math.min(1, rowHeight / frame.range)) end
	else
		frame.slider:SetMinMaxValues(0, frame.range)
	end
	frame.slider:SetShown(overflow)
	position(frame, anchor)
	frame:Show()
	if overflow then
		local row = frame.selectedRow
		local offset = row and math.floor(row.offset + (row:GetHeight() - height) / 2 + .5) or 0
		scrollTo(frame, offset)
	else
		frame.scroll:SetVerticalScroll(0)
	end
	return frame
end

function Menu.OpenMenu(owner, description, anchor)
	if not description:HasElements() or not hasVisibleRegion(owner) then return end
	requestID = requestID + 1
	local request = requestID
	Menu.CloseMenus()
	if request ~= requestID then return end
	local opened = setmetatable({ owner = owner }, Handle)
	session = opened
	local frame = render(description, 1, nil, anchor)
	frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
	enableGamePad(frame)
	playSound("IG_MAINMENU_OPTION_CHECKBOX_ON")
	return opened
end

function Menu.CreateContextMenu(owner, generator, ...)
	local description = Menu.CreateRootMenuDescription()
	generator(owner or UIParent, description, ...)
	return Menu.OpenMenu(owner, description)
end
