-- NexoR | Core/Window | Origin: original NexoR module (window/tab/element API shape informed by WindUI).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local Core = script.Parent
local Root = Core.Parent
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Maid = require(Core.Maid)
local Signal = require(Core.Signal)
local Themes = require(Core.Themes)
local Animations = require(Core.Animations)
local Localization = require(Core.Localization)
local Notifications = require(Core.Notifications)
local Configuration = require(Core.Configuration)
local InputRouter = require(Core.InputRouter)
local Navigation = require(Core.Navigation)
local Icons = require(Core.Icons)
local Assets = require(Root.Assets)
local Dialog = require(Root.Components.Dialog)
local Popup = require(Root.Components.Popup)
local RadialMenu = require(Root.Components.RadialMenu)
local Tooltip = require(Root.Components.Tooltip)
local Pages = require(Root.Pages)

local HEADER, SIDEBAR, SIDEBAR_COMPACT = 48, 172, 52

local Window = {}
Window.__index = Window

local function defaultState()
	return {
		uiScale = 1, mobileMode = "auto", compact = false, floatingButton = true,
		floatingSize = 48, blur = false, toggleKey = "RightShift",
	}
end

local function keyFromName(name)
	local ok, item = pcall(function()
		return Enum.KeyCode[name]
	end)
	return ok and item or nil
end

local function isBool(v)
	return typeof(v) == "boolean"
end

local VALID = {
	uiScale = function(v)
		return typeof(v) == "number" and v >= 0.6 and v <= 1.4
	end,
	mobileMode = function(v)
		return v == "auto" or v == "on" or v == "off"
	end,
	compact = isBool,
	floatingButton = isBool,
	blur = isBool,
	floatingSize = function(v)
		return typeof(v) == "number" and v >= 36 and v <= 72
	end,
	toggleKey = function(v)
		return typeof(v) == "string" and v ~= "Unknown" and keyFromName(v) ~= nil
	end,
}

-- Flag values must survive JSON.
local function encode(value)
	local kind = typeof(value)
	if kind == "Color3" then
		return { __type = "Color3", value = value:ToHex() }
	elseif kind == "EnumItem" then
		return { __type = "KeyCode", value = value.Name }
	elseif kind == "table" then
		local out = {}
		for i, v in ipairs(value) do
			out[i] = encode(v)
		end
		return out
	end
	return value
end

local function decode(value)
	if typeof(value) ~= "table" then
		return value
	end
	if value.__type == "Color3" then
		local ok, color = pcall(Color3.fromHex, tostring(value.value))
		return ok and color or nil
	elseif value.__type == "KeyCode" then
		return keyFromName(value.value)
	end
	local out = {}
	for i, v in ipairs(value) do
		out[i] = decode(v)
	end
	return out
end

-- Tries each URI; keeps the fallback visible if none loads.
local function loadImage(image, sources, onSuccess)
	task.spawn(function()
		for _, uri in ipairs(sources) do
			if not image.Parent then
				return
			end
			image.Image = uri
			local loaded = false
			pcall(function()
				ContentProvider:PreloadAsync({ uri }, function(_, status)
					loaded = status == Enum.AssetFetchStatus.Success
				end)
			end)
			if loaded then
				if onSuccess then
					onSuccess()
				end
				return
			end
		end
		image.Image = ""
	end)
end

function Window.new(library, config)
	local player = Players.LocalPlayer
	assert(player or config.Parent, "NexoR needs a LocalPlayer (client) or a Parent in CreateWindow")
	local self = setmetatable({
		Library = library, Config = config,
		Title = config.Title or "NexoR", Author = config.Author or "Omartf14", Version = config.Version or library.Version,
		Maid = Maid.new(), Flags = {}, State = defaultState(), IsOpen = false, Minimized = false, Destroyed = false,
		StorageChanged = Signal.new(), _synced = {}, _elements = {},
	}, Window)
	if config.Blur ~= nil then
		self.State.blur = config.Blur == true
	end
	if config.UIScale and VALID.uiScale(config.UIScale) then
		self.State.uiScale = config.UIScale
	end
	if config.ToggleKey then
		local name = typeof(config.ToggleKey) == "EnumItem" and config.ToggleKey.Name or config.ToggleKey
		if VALID.toggleKey(name) then
			self.State.toggleKey = name
		end
	end

	local theme = Themes.new(config.Theme or "NexoR Orange")
	local loc = Localization.new(config.Language or "auto")
	local anim = Animations.new()
	local ok, reduced = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	if ok and reduced then
		anim.Enabled = false
	end
	local input = InputRouter.new(self.Maid)

	local parent = config.Parent or player:WaitForChild("PlayerGui")
	self.Gui = self.Maid:Give(Creator.new("ScreenGui", { Name = "NexoR", DisplayOrder = 50, Parent = parent }))
	self.Overlay = self.Maid:Give(Creator.new("ScreenGui", { Name = "NexoR_Overlay", DisplayOrder = 60, Parent = parent }))
	self.ctx = { window = self, theme = theme, loc = loc, anim = anim, input = input, overlay = self.Overlay }
	self.Notifications = Notifications.new(self.ctx, self.Overlay)
	self.Store = Configuration.new(config.Storage)

	self:_build()
	self:_buildFloating()
	if config.BuiltInPages ~= false then
		Pages(self)
	end

	self.Maid:Give(input:BindKey(function()
		return keyFromName(self.State.toggleKey)
	end, function()
		self:Toggle()
	end))
	self.Maid:Give(self.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:_applyLayout()
	end))
	self.Maid:Give(function()
		if self._blur then
			self._blur:Destroy()
			self._blur = nil
		end
	end)

	self:Open()
	task.defer(function()
		self:_start()
	end)
	return self
end

-- Brand mark: the provided logo asset, with an "N" tile while it loads or if it fails.
function Window:BrandMark(parent, size)
	local theme = self.ctx.theme
	local holder = Creator.new("Frame", { Name = "Mark", Size = UDim2.fromOffset(size, size), Parent = parent })
	theme:Bind(holder, { BackgroundColor3 = "Primary" })
	Creator.new("UICorner", { CornerRadius = UDim.new(0.25, 0), Parent = holder })
	local fallback = Creator.new("TextLabel", { Size = UDim2.fromScale(1, 1), Text = "N", TextSize = math.floor(size * 0.6), TextXAlignment = Enum.TextXAlignment.Center, Parent = holder })
	theme:Bind(fallback, { TextColor3 = "OnPrimary", Font = "FontBold" })
	local image = Creator.new("ImageLabel", { Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit, ZIndex = 2, Parent = holder })
	loadImage(image, Assets.Logo, function()
		fallback.Visible = false
		holder.BackgroundTransparency = 1
	end)
	return holder
end

function Window:_build()
	local ctx, theme = self.ctx, self.ctx.theme
	local main = Creator.new("CanvasGroup", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 440), Visible = false, Active = true, Parent = self.Gui })
	theme:Bind(main, { BackgroundColor3 = "Background", BackgroundTransparency = "WindowTransparency" })
	local corner = Creator.new("UICorner", { Parent = main })
	theme:Bind(corner, { CornerRadius = function(t)
		return UDim.new(0, math.floor(t.CornerRadius * 1.5))
	end })
	UI.stroke(ctx, main)
	self.Main = main
	self.Scale = Creator.new("UIScale", { Parent = main })

	local header = Creator.new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, HEADER), Parent = main })
	theme:Bind(header, { BackgroundColor3 = "Surface", BackgroundTransparency = "BackgroundTransparency" })
	local texture = Creator.new("ImageLabel", { Name = "Texture", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop, ImageTransparency = 0.88, Parent = header })
	loadImage(texture, Assets.Texture)
	local line = Creator.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 1), ZIndex = 2, Parent = header })
	theme:Bind(line, { BackgroundColor3 = "Border", BackgroundTransparency = "BorderTransparency" })

	local drag = Creator.new("TextButton", { Name = "DragArea", BackgroundTransparency = 1, Size = UDim2.new(1, -240, 1, 0), ZIndex = 2, Parent = header })
	self.DragArea = drag
	local mark = self:BrandMark(drag, 30)
	mark.Position = UDim2.fromOffset(10, 9)
	local title = UI.label(ctx, { Position = UDim2.fromOffset(48, 7), Size = UDim2.new(1, -52, 0, 18), TextSize = 16, Text = self.Title, TextTruncate = Enum.TextTruncate.AtEnd, Parent = drag }, "Text", "FontBold")
	UI.label(ctx, { Position = UDim2.fromOffset(48, 26), Size = UDim2.new(1, -52, 0, 14), TextSize = 11, Text = "v" .. self.Version .. " by " .. self.Author, TextTruncate = Enum.TextTruncate.AtEnd, Parent = drag }, "SubText", "Font")
	self.TitleLabel = title

	local searchHolder = Creator.new("Frame", { Name = "SearchHolder", BackgroundTransparency = 1, Position = UDim2.new(1, -232, 0, 10), Size = UDim2.fromOffset(150, 28), ZIndex = 2, Parent = header })
	local search = Creator.new("TextBox", { Name = "Search", Size = UDim2.fromScale(1, 1), TextSize = 13, ClipsDescendants = true, Parent = searchHolder })
	theme:Bind(search, { BackgroundColor3 = "Element", TextColor3 = "Text", PlaceholderColor3 = "SubText", Font = "Font" })
	UI.corner(ctx, search)
	UI.stroke(ctx, search)
	UI.padding(search, 0, 8, 0, 26)
	ctx.loc:Bind(search, "PlaceholderText", "common.search")
	local searchIcon = Icons.Create(ctx, "search", 12, "SubText", searchHolder)
	searchIcon.Position = UDim2.fromOffset(8, 8)
	searchIcon.ZIndex = 2
	self.SearchHolder, self.SearchBox = searchHolder, search

	local function headerButton(name, icon, x)
		local button = Creator.new("TextButton", { Name = name, Position = UDim2.new(1, x, 0, 10), Size = UDim2.fromOffset(28, 28), ZIndex = 2, Parent = header })
		theme:Bind(button, { BackgroundColor3 = "Element" })
		UI.corner(ctx, button)
		local glyph = Icons.Create(ctx, icon, 12, "Text", button)
		glyph.Position = UDim2.fromOffset(8, 8)
		UI.hover(ctx, button)
		return button
	end
	self.MinimizeButton = headerButton("Minimize", "minus", -72)
	self.CloseButton = headerButton("Close", "x", -38)
	self.MinimizeButton.Activated:Connect(function()
		if self.Minimized then
			self:Restore()
		else
			self:Minimize()
		end
	end)
	self.CloseButton.Activated:Connect(function()
		self:Close()
	end)

	local body = Creator.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HEADER), Size = UDim2.new(1, 0, 1, -HEADER), Parent = main })
	local sidebar = Creator.new("ScrollingFrame", { Name = "Sidebar", Size = UDim2.new(0, SIDEBAR, 1, 0), ScrollBarThickness = 0, Parent = body })
	theme:Bind(sidebar, { BackgroundColor3 = "Surface", BackgroundTransparency = "BackgroundTransparency" })
	UI.padding(sidebar, 8)
	UI.list(sidebar, 2)
	local content = Creator.new("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.fromOffset(SIDEBAR, 0), Size = UDim2.new(1, -SIDEBAR, 1, 0), ClipsDescendants = true, Parent = body })
	self.Body, self.Sidebar, self.Content = body, sidebar, content
	self.Navigation = Navigation.new(ctx, sidebar, content)
	search:GetPropertyChangedSignal("Text"):Connect(function()
		self.Navigation:Filter(search.Text)
	end)

	drag.InputBegan:Connect(function(inputObject)
		if not InputRouter.isPointer(inputObject) then
			return
		end
		local start, origin = inputObject.Position, main.Position
		ctx.input:Drag(inputObject, function(position)
			self:_moveTo(origin.X.Scale, origin.X.Offset + position.X - start.X, origin.Y.Scale, origin.Y.Offset + position.Y - start.Y)
		end)
	end)
end

function Window:ScreenSize()
	local size = self.Gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return Vector2.new(1280, 720)
	end
	return size
end

-- Keeps the header on screen while dragging.
function Window:_moveTo(sx, ox, sy, oy)
	local screen = self:ScreenSize()
	local scale = self.Scale.Scale
	local width, height = self.Main.Size.X.Offset * scale, self.Main.Size.Y.Offset * scale
	local x = math.clamp(sx * screen.X + ox, 60 - width / 2, screen.X - 60 + width / 2)
	local top = height / 2
	local y = math.clamp(sy * screen.Y + oy, top, math.max(top, screen.Y - HEADER * scale + top))
	self.Main.Position = UDim2.new(sx, x - sx * screen.X, sy, y - sy * screen.Y)
end

function Window:_buildFloating()
	local ctx, theme = self.ctx, self.ctx.theme
	local button = Creator.new("TextButton", { Name = "FloatingButton", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 40, 0.5, 0), Size = UDim2.fromOffset(48, 48), Visible = false, ZIndex = 5, Parent = self.Gui })
	theme:Bind(button, { BackgroundColor3 = "Surface" })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = button })
	local stroke = Creator.new("UIStroke", { Thickness = 2, Parent = button })
	theme:Bind(stroke, { Color = "Primary" })
	local mark = self:BrandMark(button, 28)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	mark.Position = UDim2.fromScale(0.5, 0.5)
	button.InputBegan:Connect(function(inputObject)
		if not InputRouter.isPointer(inputObject) then
			return
		end
		local start, origin, moved = inputObject.Position, button.Position, false
		ctx.input:Drag(inputObject, function(position)
			local dx, dy = position.X - start.X, position.Y - start.Y
			if moved or math.abs(dx) + math.abs(dy) > 8 then
				moved = true
				local screen = self:ScreenSize()
				local half = self.State.floatingSize / 2
				local x = math.clamp(origin.X.Scale * screen.X + origin.X.Offset + dx, half, screen.X - half)
				local y = math.clamp(origin.Y.Scale * screen.Y + origin.Y.Offset + dy, half, screen.Y - half)
				button.Position = UDim2.fromOffset(x, y)
			end
		end, function()
			if not moved then
				self:Toggle()
			end
		end)
	end)
	self.Floating = button
end

function Window:IsMobile()
	local mode = self.State.mobileMode
	if mode ~= "auto" then
		return mode == "on"
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

function Window:_applyLayout()
	if self.Destroyed then
		return
	end
	local screen = self:ScreenSize()
	local mobile = self:IsMobile()
	local compact = self.State.compact or (mobile and screen.X < 700)
	local base = compact and Vector2.new(470, 330) or (self.Config.Size or Vector2.new(640, 440))
	self.Compact, self.BaseSize = compact, base
	local fit = math.min((screen.X - 16) / base.X, (screen.Y - 16) / base.Y)
	self.TargetScale = math.max(0.3, math.min(self.State.uiScale, fit))
	self.Main.Size = UDim2.fromOffset(base.X, self.Minimized and HEADER or base.Y)
	if self.IsOpen then
		self.Scale.Scale = self.TargetScale
	end
	local side = compact and SIDEBAR_COMPACT or SIDEBAR
	self.Sidebar.Size = UDim2.new(0, side, 1, 0)
	self.Content.Position = UDim2.fromOffset(side, 0)
	self.Content.Size = UDim2.new(1, -side, 1, 0)
	self.Navigation:SetCompact(compact)
	self.Navigation:SetTouch(mobile)
	self.SearchHolder.Size = UDim2.fromOffset(compact and 110 or 150, 28)
	self.SearchHolder.Position = UDim2.new(1, compact and -192 or -232, 0, 10)
	self.DragArea.Size = UDim2.new(1, compact and -200 or -240, 1, 0)
	self:_updateFloating()
end

function Window:_updateFloating()
	local button = self.Floating
	if not button then
		return
	end
	-- Without a keyboard the button is the only way back, so it is always shown when closed.
	local whenClosed = not self.IsOpen and (self.State.floatingButton or not UserInputService.KeyboardEnabled)
	button.Visible = whenClosed or (self.State.floatingButton and self:IsMobile())
	button.Size = UDim2.fromOffset(self.State.floatingSize, self.State.floatingSize)
end

function Window:_updateBlur()
	local want = self.State.blur and self.IsOpen and not self.Destroyed
	if want and not self._blur then
		self._blur = Creator.new("BlurEffect", { Name = "NexoRBlur", Size = 0, Parent = Lighting })
	end
	local blur = self._blur
	if blur then
		self.ctx.anim:Play("Element", blur, { Size = want and 14 or 0 }, function()
			if self._blur == blur and not (self.State.blur and self.IsOpen) then
				blur:Destroy()
				self._blur = nil
			end
		end)
	end
end

function Window:Open()
	if self.Destroyed then
		return
	end
	local wasOpen = self.IsOpen
	self.IsOpen = true
	self:_applyLayout()
	if not wasOpen then
		local anim = self.ctx.anim
		self.Main.Visible = true
		self.Scale.Scale = self.TargetScale * (1 - anim:Offset(0.08, "WindowOpen"))
		self.Main.GroupTransparency = anim:IsEnabled("WindowOpen") and 1 or 0
		anim:Play("WindowOpen", self.Scale, { Scale = self.TargetScale })
		anim:Play("WindowOpen", self.Main, { GroupTransparency = 0 })
	end
	self:_updateBlur()
end

function Window:Close()
	if self.Destroyed or not self.IsOpen then
		return
	end
	self.IsOpen = false
	local anim = self.ctx.anim
	anim:Play("WindowClose", self.Scale, { Scale = self.TargetScale * (1 - anim:Offset(0.08, "WindowClose")) })
	anim:Play("WindowClose", self.Main, { GroupTransparency = 1 }, function()
		if not self.IsOpen then
			self.Main.Visible = false
		end
	end)
	self:_updateBlur()
	self:_updateFloating()
	if not self._hinted then
		self._hinted = true
		self:Notify({ Title = self.Title, Description = self.ctx.loc:Translate("window.reopenHint", self.State.toggleKey), Duration = 4 })
	end
end

function Window:Toggle()
	if self.IsOpen then
		self:Close()
	else
		self:Open()
	end
end

-- Collapses to the title bar, keeping the top edge in place.
function Window:_setHeight(height)
	local old = self.Main.Size.Y.Offset
	local position = self.Main.Position
	local shift = (height - old) * self.TargetScale / 2
	self.ctx.anim:Play("Element", self.Main, {
		Size = UDim2.fromOffset(self.BaseSize.X, height),
		Position = UDim2.new(position.X.Scale, position.X.Offset, position.Y.Scale, position.Y.Offset + shift),
	})
end

function Window:Minimize()
	if self.Minimized or self.Destroyed then
		return
	end
	self.Minimized = true
	self.Body.Visible = false
	self:_setHeight(HEADER)
end

function Window:Restore()
	if not self.Minimized or self.Destroyed then
		return
	end
	self.Minimized = false
	self.Body.Visible = true
	self:_setHeight(self.BaseSize.Y)
end

-- Re-reads every synced control from the current state.
function Window:Sync(element, getter)
	table.insert(self._synced, { element, getter })
	element:Set(getter(), true)
	return element
end

function Window:RefreshControls()
	for _, entry in ipairs(self._synced) do
		local element = entry[1]
		if not element._dead then
			element:Set(entry[2](), true)
		end
	end
end

function Window:_changed()
	if self._refreshQueued then
		return
	end
	self._refreshQueued = true
	task.defer(function()
		self._refreshQueued = false
		if not self.Destroyed then
			self:RefreshControls()
		end
	end)
end

function Window:_setState(key, value)
	if not VALID[key](value) then
		return false
	end
	self.State[key] = value
	self:_changed()
	return true
end

function Window:SetUIScale(scale)
	if self:_setState("uiScale", scale) then
		self:_applyLayout()
	end
end

function Window:SetCompact(value)
	if self:_setState("compact", value) then
		self:_applyLayout()
	end
end

function Window:SetMobileMode(mode)
	if self:_setState("mobileMode", mode) then
		self:_applyLayout()
	end
end

function Window:SetFloatingButton(value)
	if self:_setState("floatingButton", value) then
		self:_updateFloating()
	end
end

function Window:SetFloatingSize(size)
	if self:_setState("floatingSize", size) then
		self:_updateFloating()
	end
end

function Window:ResetFloatingPosition()
	self.Floating.Position = UDim2.new(0, 40, 0.5, 0)
end

function Window:SetBlur(value)
	if self:_setState("blur", value) then
		self:_updateBlur()
	end
end

function Window:SetToggleKey(key)
	local name = typeof(key) == "EnumItem" and key.Name or key
	self:_setState("toggleKey", name)
end

function Window:SetTheme(name)
	local ok = self.ctx.theme:SetTheme(name)
	self:_changed()
	return ok
end

function Window:SetThemeValue(key, value)
	local ok = self.ctx.theme:Override(key, value)
	self:_changed()
	return ok
end

-- Primary color plus the matching light shade.
function Window:SetPrimary(color)
	self.ctx.theme.Overrides.Light = color:Lerp(Color3.new(1, 1, 1), 0.22)
	return self:SetThemeValue("Primary", color)
end

-- Accent: primary, light and secondary shades together.
function Window:SetAccent(color)
	self.ctx.theme.Overrides.Secondary = color:Lerp(Color3.new(0, 0, 0), 0.18)
	return self:SetPrimary(color)
end

function Window:_persistThemes()
	local custom = self.ctx.theme:Export().custom
	task.spawn(function()
		self.Store:SetPreference("themes", custom)
	end)
end

function Window:SaveThemeAs(name)
	local ok = self.ctx.theme:SaveCustom(name)
	if ok then
		self:_persistThemes()
		self:_changed()
	end
	return ok
end

function Window:DeleteTheme(name)
	local ok = self.ctx.theme:DeleteCustom(name)
	if ok then
		self:_persistThemes()
		self:_changed()
	end
	return ok
end

-- Theme applied on the next start (and now).
function Window:SetDefaultTheme(name)
	if not self:SetTheme(name) then
		return false
	end
	return self.Store:SetPreference("defaultTheme", name)
end

function Window:SetLanguage(code)
	local ok = self.ctx.loc:SetLanguage(code)
	self:_changed()
	return ok
end

function Window:ResetInterface()
	local state = defaultState()
	state.toggleKey = self.State.toggleKey
	self.State = state
	local theme = self.ctx.theme
	theme:SetTheme(theme:Resolve(self.Config.Theme or "") and self.Config.Theme or "NexoR Orange")
	self.ctx.anim:Reset()
	self.ctx.loc:SetLanguage(self.Config.Language or "auto")
	self.Notifications.Prefs = { enabled = true, position = "BottomRight", duration = 4 }
	self._loadedFlags = nil
	for _, element in pairs(self.Flags) do
		if element.Options.Default ~= nil then
			element:Set(element.Options.Default)
		end
	end
	self.Main.Position = UDim2.fromScale(0.5, 0.5)
	self.Floating.Position = UDim2.new(0, 40, 0.5, 0)
	self:Restore()
	self:_applyLayout()
	self:_updateBlur()
	self:RefreshControls()
end

function Window:_registerFlag(flag, element)
	self.Flags[flag] = element
	local saved = self._loadedFlags and self._loadedFlags[flag]
	if saved ~= nil and element.Set then
		-- Deferred so the developer's Create call has returned before the callback runs.
		task.defer(function()
			if not element._dead then
				element:Set(decode(saved))
			end
		end)
	end
end

function Window:ExportState()
	-- Keep loaded values for flags whose elements do not exist (yet).
	local flags = table.clone(self._loadedFlags or {})
	for flag, element in pairs(self.Flags) do
		if element.Get then
			flags[flag] = encode(element:Get())
		end
	end
	return {
		version = 1,
		theme = self.ctx.theme:Export(),
		animations = self.ctx.anim:Export(),
		language = self.ctx.loc.Preference,
		notifications = table.clone(self.Notifications.Prefs),
		interface = table.clone(self.State),
		flags = flags,
	}
end

-- Every field is validated; unknown or invalid values are ignored.
function Window:ImportState(data)
	if typeof(data) ~= "table" then
		return false
	end
	self.ctx.theme:Import(data.theme)
	self.ctx.anim:Import(data.animations)
	if typeof(data.language) == "string" then
		self.ctx.loc:SetLanguage(data.language)
	end
	if typeof(data.notifications) == "table" then
		for key, value in pairs(data.notifications) do
			self.Notifications:SetPreference(key, value)
		end
	end
	if typeof(data.interface) == "table" then
		for key, value in pairs(data.interface) do
			if VALID[key] and VALID[key](value) then
				self.State[key] = value
			end
		end
	end
	if typeof(data.flags) == "table" then
		self._loadedFlags = data.flags
		for flag, value in pairs(data.flags) do
			local element = self.Flags[flag]
			if element and element.Set then
				element:Set(decode(value))
			end
		end
	end
	self:_applyLayout()
	self:_updateBlur()
	self:RefreshControls()
	return true
end

-- The storage methods may yield when the DataStore bridge is used.
function Window:SaveConfig(name)
	return self.Store:Save(name, self:ExportState())
end

function Window:LoadConfig(name)
	local data, err = self.Store:Load(name)
	if not data then
		return false, err
	end
	self:ImportState(data)
	return true
end

function Window:DeleteConfig(name)
	return self.Store:Delete(name)
end

function Window:RenameConfig(old, new)
	return self.Store:Rename(old, new)
end

function Window:ListConfigs()
	return self.Store:List()
end

function Window:SetDefaultConfig(name)
	return self.Store:SetDefault(name)
end

function Window:SetAutoLoad(value)
	return self.Store:SetAutoLoad(value)
end

function Window:_start()
	if not self.Config.Storage then
		local remote = ReplicatedStorage:WaitForChild("NexoRStorage", 5)
		if not (remote and remote:IsA("RemoteFunction")) or self.Destroyed then
			return
		end
		self.Store = Configuration.new(Configuration.RemoteStorage(remote, self.Config.ConfigKey or "default"))
	end
	local store = self.Store
	local root = store:Root()
	if self.Destroyed then
		return
	end
	if root then
		self.ctx.theme:ImportCustom(store:GetPreference("themes"))
		local preferred = store:GetPreference("defaultTheme")
		if typeof(preferred) == "string" then
			self:SetTheme(preferred)
		end
		if root.autoLoad and root.default then
			local ok, err = self:LoadConfig(root.default)
			if not ok then
				warn("[NexoR] auto-load failed: " .. tostring(err))
			end
		end
	end
	self.StorageChanged:Fire()
end

function Window:CreateTab(options)
	if typeof(options) == "string" then
		options = { Name = options }
	end
	options = options or {}
	local name = options.Name or "Tab"
	local id = string.lower(name)
	local existing = self.Navigation.ById[id]
	if existing then
		return existing
	end
	return self.Navigation:AddTab({ Id = id, Name = name, NameKey = options.NameKey, Icon = options.Icon, Order = options.Order })
end

function Window:SelectTab(target)
	local tab = target
	if typeof(target) == "string" then
		tab = self.Navigation.ById[string.lower(target)]
	end
	if tab then
		self.Navigation:Select(tab)
	end
	return tab
end

function Window:Notify(options)
	if self.Destroyed then
		return nil
	end
	return self.Notifications:Push(options)
end

function Window:Dialog(options)
	return Dialog.Open(self.ctx, options or {})
end

function Window:Confirm(options)
	return Dialog.Confirm(self.ctx, options or {})
end

function Window:Popup(options)
	return Popup.Open(self.ctx, options or {})
end

function Window:CreateRadialMenu(options)
	local menu = RadialMenu.new(self.ctx, options or {})
	self.Maid:Give(menu)
	return menu
end

function Window:AttachTooltip(guiObject, text)
	Tooltip.Attach(self.ctx, guiObject, text)
end

function Window:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	self.IsOpen = false
	self.Notifications:Destroy()
	for element in pairs(table.clone(self._elements)) do
		element:_cleanup()
	end
	self.Maid:Clean()
	local windows = self.Library.Windows
	local i = table.find(windows, self)
	if i then
		table.remove(windows, i)
	end
end

return Window
