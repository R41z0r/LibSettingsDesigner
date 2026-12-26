-- Run from the library checkout or pass the renderer file as the first argument.
local path = arg[1] or "runtime/LibSettingsDesigner/LibSettingsDesignerContextMenu.lua"
local objects = {}
local methods = {}
local env = setmetatable({
	UISpecialFrames = {},
	MenuResponse = { Close = 1, CloseAll = 2, Refresh = 3, Open = 4 },
}, { __index = _G })
env._G = env
env.NORMAL_FONT_COLOR = { GetRGBA = function() return 1, 0.82, 0, 1 end }
env.DISABLED_FONT_COLOR = { GetRGBA = function() return 0.5, 0.5, 0.5, 1 end }
env.MenuUtil = setmetatable({}, { __index = function() error("Used Blizzard MenuUtil") end })
env.Menu = setmetatable({}, { __index = function() error("Used Blizzard Menu") end })

local function object(kind, parent, name)
	local self = setmetatable({
		kind = kind, parent = parent, name = name, shown = true, enabled = true, scripts = {}, events = {},
		width = 100, height = 30, value = 0, text = "", left = 300, top = 400,
	}, { __index = methods })
	objects[#objects + 1] = self
	if name then env[name] = self end
	return self
end

function methods:SetScript(event, script) self.scripts[event] = script end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event, hook)
	local previous = self.scripts[event]
	self.scripts[event] = function(frame, ...)
		if previous then previous(frame, ...) end
		hook(frame, ...)
	end
end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:UnregisterAllEvents() self.events = {} end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:SetShown(shown)
	if self.shown == shown then return end
	self.shown = shown
	local script = self.scripts[shown and "OnShow" or "OnHide"]
	if script then script(self) end
end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:IsMouseOver() return self.hover == true end
function methods:SetEnabled(enabled) self.enabled = enabled end
function methods:IsEnabled() return self.enabled end
function methods:EnableMouse(enabled) self.mouseEnabled = enabled end
function methods:Enable() self.enabled = true end
function methods:Disable() self.enabled = false end
function methods:GetName() return self.name end
function methods:GetParent() return self.parent end
function methods:SetParent(parent) self.parent = parent end
function methods:GetFrameStrata() return "MEDIUM" end
function methods:GetFrameLevel() return 1 end
function methods:GetEffectiveScale() return 1 end
function methods:SetSize(width, height) self.width, self.height = width, height end
function methods:SetWidth(width) self.width = width end
function methods:SetHeight(height) self.height = height end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetTop() return self.top end
function methods:GetBottom() return self.top - self.height end
function methods:GetLeft() return self.left end
function methods:GetRight() return self.left + self.width end
function methods:GetRect() return self:GetLeft(), self:GetBottom(), self:GetWidth(), self:GetHeight() end
function methods:SetPoint(...)
	self.point = { ... }
end
function methods:ClearAllPoints() self.point = nil end
function methods:SetText(text) self.text = text or "" end
function methods:GetText() return self.text end
function methods:GetStringWidth() return #self.text * 7 end
methods.GetUnboundedStringWidth = methods.GetStringWidth
function methods:CreateTexture() return object("Texture", self) end
function methods:GetThumbTexture()
	self.thumb = self.thumb or self:CreateTexture()
	return self.thumb
end
function methods:GetHighlightTexture()
	self.highlight = self.highlight or self:CreateTexture()
	return self.highlight
end
function methods:CreateFontString() return object("FontString", self) end
function methods:SetScrollChild(child) self.scrollChild = child end
function methods:SetVerticalScroll(offset) self.offset = offset end
function methods:GetVerticalScroll() return self.offset or 0 end
function methods:GetVerticalScrollRange() return math.max(0, self.scrollChild.height - self.height) end
function methods:SetMinMaxValues(min, max) self.min, self.max = min, max end
function methods:GetMinMaxValues() return self.min, self.max end
function methods:SetValue(value)
	self.value = value
	if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
function methods:GetValue() return self.value end
function methods:SetOwner(owner) self.owner = owner end
function methods:IsOwned(owner) return self.owner == owner end
function methods:ClearLines() self.text = "" end
function methods:LockHighlight() self.highlighted = true end
function methods:UnlockHighlight() self.highlighted = false end

for name in ([[
	SetAtlas SetAllPoints SetAlpha SetBlendMode SetBackdrop SetBackdropColor SetBackdropBorderColor
	SetClampedToScreen SetClipsChildren SetColorTexture SetFontObject SetFrameLevel SetFrameStrata
	SetHighlightTexture SetNormalTexture SetPushedTexture SetJustifyH SetJustifyV SetMaxLines
	SetNonSpaceWrap SetWordWrap SetOrientation SetScale SetTexCoord SetTexture SetThumbTexture
	SetValueStep SetObeyStepOnDrag SetVertexColor SetDrawLayer SetTextColor EnableMouseWheel
	EnableKeyboard EnableGamePadButton SetPropagateKeyboardInput RegisterForClicks SetMouseMotionEnabled
	SetMouseClickEnabled RegisterForDrag SetHitRectInsets SetToplevel
]]):gmatch("%S+") do
	methods[name] = function() end
end

env.CreateFrame = function(kind, name, parent, template)
	assert(not (template or ""):find("MenuTemplate"), "Used a Blizzard menu template")
	return object(kind, parent, name)
end
env.UIParent = object("Frame")
env.UIParent:SetSize(1024, 768)
env.WorldFrame = env.UIParent
env.GameTooltip = object("Tooltip")
env.C_Texture = { GetAtlasInfo = function() return {} end }
env.GetCursorPosition = function() return 300, 400 end
env.GetTime = function() return 100 end
local gamepadMode, combat = false, false
env.InCombatLockdown = function() return combat end
env.InputUtil = { IsGamepadUIEnabled = function() return gamepadMode end }
env.SOUNDKIT = {}
env.PlaySound = function() end

local addon = {}
assert(loadfile(path, "t", env))("PrivateMenuTest", addon)
local api = assert(addon.LibSettingsDesigner.ContextMenu)
assert(#objects == 2, "Opening a menu should be the first time widgets are created")

local owner = object("Button", env.UIParent)
local selection, choice, refreshes, resets = false, nil, 0, 0
local clickedAfterClose
local handle = assert(api.CreateContextMenu(owner, function(button, root, value)
	assert(button == owner and value == "builder argument")
	root:CreateTitle("Title")
	root:CreateDivider()
	local checkbox = root:CreateCheckbox("Toggle", function(key)
		assert(key == "key")
		return selection
	end, function(key)
		assert(key == "key")
		selection = not selection
	end, "key")
	checkbox:SetTooltip(function(tooltip) tooltip:SetText("Description") end)
	checkbox:AddInitializer(function(frame)
		refreshes = refreshes + 1
		frame.fontString:SetText("Toggle")
	end)
	checkbox:AddResetter(function() resets = resets + 1 end)
	root:CreateButton("Disabled", function() error("Disabled callback ran") end):SetEnabled(false)
	local group = root:CreateButton("Submenu")
	group:CreateRadio("Choice", function(value) return choice == value end, function(value)
		choice = value
	end, 17)
	root:CreateButton("Reopen", function()
		clickedAfterClose = api.CreateContextMenu(owner, function(_, new)
			new:CreateButton("Reopened")
		end)
	end)
end, "builder argument"))

local function getRow(label)
	for _, frame in ipairs(objects) do
		if frame:IsVisible() and frame.scripts.OnClick and (frame.fontString or frame.text).GetText and (frame.fontString or frame.text):GetText() == label then
			return frame
		end
	end
	error("Missing visible menu row " .. label)
end

local function click(label)
	local frame = getRow(label)
	frame.scripts.OnClick(frame, "LeftButton")
end

local toggle = getRow("Toggle")
assert(toggle.leftPadding > 0 and getRow("Submenu").leftPadding == 0)
assert(toggle.menu.rows[2]:GetHeight() == 13)
toggle.scripts.OnEnter(toggle)
assert(env.GameTooltip:IsOwned(toggle) and env.GameTooltip:GetText() == "Description")
if toggle.scripts.OnLeave then toggle.scripts.OnLeave(toggle) end
click("Toggle")
assert(selection and refreshes > 1, "Checkbox selection must keep the menu open and refresh its rows")
assert(not getRow("Disabled"):IsEnabled() or getRow("Disabled").mouseEnabled == false)
click("Disabled")
click("Submenu")
click("Choice")
assert(choice == 17 and resets > 0)

local source = api.CreateRootMenuDescription()
source:SetScrollMode(56)
for index = 1, 25 do source:CreateButton("Scroll " .. index) end
local anchorUsed = false
api.OpenMenu(owner, source, { SetPoint = function(_, frame)
	anchorUsed = true
	frame:SetPoint("TOPLEFT", owner, "BOTTOMLEFT")
end })
assert(anchorUsed)
local scrollFrame
for _, frame in ipairs(objects) do
	if frame:IsVisible() and frame.scripts.OnMouseWheel then
		scrollFrame = frame
		break
	end
end
assert(scrollFrame)
assert(scrollFrame:GetHeight() == 56 + 8 + 15)
assert(scrollFrame.scrollbarSpace == scrollFrame.slider:GetWidth() + 10)
scrollFrame.scripts.OnMouseWheel(scrollFrame, -1)
assert(scrollFrame.scroll:GetVerticalScroll() > 0)

local selected = 18
local radios = api.CreateRootMenuDescription()
radios:SetScrollMode(100)
for index = 1, 25 do
	radios:CreateRadio("Option " .. index, function(value) return value == selected end, function() end, index)
end
local function checkOpening(value, expected)
	selected = value
	api.OpenMenu(owner, radios)
	assert(scrollFrame.scroll:GetVerticalScroll() == expected, "Wrong opening offset for " .. tostring(value))
	assert(scrollFrame.slider:GetValue() == expected)
end
checkOpening(18, 300)
checkOpening(25, 400)
checkOpening(1, 0)
checkOpening(nil, 0)

local checkedMouseover = false
api.SetMouseOverPredicate(function(frame)
	checkedMouseover = true
	return frame.hover == true
end)
local function globalMouseDown()
	for _, frame in ipairs(objects) do
		if frame.events.GLOBAL_MOUSE_DOWN then
			frame.scripts.OnEvent(frame, "GLOBAL_MOUSE_DOWN", "LeftButton")
		end
	end
end
globalMouseDown()
assert(checkedMouseover, "Outside clicks must use the injected mouseover helper")

local closed = 0
handle:Close()
local reopenHandle = api.CreateContextMenu(owner, function(_, root)
	root:CreateButton("Reopen", function()
		clickedAfterClose = api.CreateContextMenu(owner, function(_, description) description:CreateButton("Reopened") end)
	end)
end)
reopenHandle:SetClosedCallback(function() closed = closed + 1 end)
click("Reopen")
assert(clickedAfterClose and closed == 1)
getRow("Reopened")
reopenHandle:Close()
getRow("Reopened")
api.CloseMenus()

local rootFrame = env.PrivateMenuTestLibSettingsDesignerContextMenu
api.CreateContextMenu(owner, function(_, root)
	root:CreateButton("General"):CreateButton("Mouseover")
	root:CreateButton("Combat"):CreateButton("Always in combat")
end)
local general, combatRow = getRow("General"), getRow("Combat")
local function advance(seconds) rootFrame.scripts.OnUpdate(rootFrame, seconds) end
click("Combat")
general.scripts.OnEnter(general)
advance(0.01) -- The hit test still reports false on this frame.
general.hover = true
advance(0.10)
getRow("Mouseover")
general.scripts.OnLeave(general)
combatRow.scripts.OnEnter(combatRow)
advance(0.03)
combatRow.scripts.OnLeave(combatRow)
advance(0.2)
getRow("Mouseover") -- Crossing a sibling on the way to the submenu.
general.scripts.OnEnter(general)
combatRow.scripts.OnEnter(combatRow)
general.scripts.OnLeave(general)
advance(0.11)
getRow("Always in combat")
general.scripts.OnEnter(general)
general:Hide()
general:Show()
advance(0.2)
getRow("Always in combat")
general.scripts.OnEnter(general)
click("Combat")
advance(0.2)
getRow("Always in combat")
api.CloseMenus()

gamepadMode = true
scrollFrame.scroll:SetHeight(100) -- Mock frames do not resolve opposing anchors.
checkOpening(18, 300)
assert(scrollFrame.rows[18].highlighted)
api.CloseMenus()
local chosen
api.CreateContextMenu(owner, function(_, root)
	root:CreateButton("Not selectable"):SetEnabled(false)
	local group = root:CreateButton("Gamepad group")
	group:CreateButton("Gamepad option", function() chosen = true end)
end)
local input = assert(rootFrame.gamepad)
local sendButton = assert(input.scripts.OnGamePadButtonDown)
sendButton(input, "PADDRIGHT")
sendButton(input, "PAD1")
assert(chosen and not rootFrame:IsShown(), "Gamepad selection must use the active submenu")

api.CreateContextMenu(owner, function(_, root) root:CreateButton("Open in combat") end)
combat = true
rootFrame.scripts.OnEvent(rootFrame, "PLAYER_REGEN_DISABLED")
assert(not input:IsShown())
rootFrame:Hide()
assert(not rootFrame.events.GLOBAL_MOUSE_DOWN, "Hiding the Escape frame must tear down menu state")

print("Private menu builders, response semantics, scroll, submenu, tooltip, mouseover and close lifecycle passed")
