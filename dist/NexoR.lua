-- NexoR UI Library v1.0.0
-- Developer and owner: Omartf14. Single-file distribution built by tools/build.py.
-- Do not edit: change the files in src/ and rebuild.
-- Source SHA-256: a3724537d2a024bf25f2e6abb1c9ae290cc46fdb97d218c1020bb622ce6a5b0c
-- Usage: local NexoR = loadstring(game:HttpGet("<URL of this file or of loader/loader.lua>"))()

-- ---------------------------------------------------------------------------------------------
-- Module system: gives every embedded file its own `script` object and a `require` that resolves it.
-- ---------------------------------------------------------------------------------------------
local realRequire = require
local NODE = {}
NODE.__index = function(node, key)
	local child = rawget(node, "Children")[key]
	if child == nil then
		error(("NexoR bundle: %q is not a member of %q"):format(tostring(key), rawget(node, "Name")), 2)
	end
	return child
end
NODE.__tostring = function(node)
	return "NexoR." .. rawget(node, "Name")
end

local root = setmetatable({ Name = "NexoR", Parent = nil, Children = {}, Class = "ModuleScript" }, NODE)

local function nodeAt(path)
	local node = root
	if path == "" then
		return node
	end
	for part in string.gmatch(path, "[^.]+") do
		local child = rawget(node, "Children")[part]
		if not child then
			child = setmetatable({ Name = part, Parent = node, Children = {}, Class = "Folder" }, NODE)
			rawget(node, "Children")[part] = child
		end
		node = child
	end
	return node
end

local function define(path, factory)
	local node = nodeAt(path)
	rawset(node, "Factory", factory)
	rawset(node, "Class", "ModuleScript")
end

local results, running = {}, {}

local function bundleRequire(target)
	if getmetatable(target) ~= NODE then
		return realRequire(target)
	end
	local factory = rawget(target, "Factory")
	if not factory then
		error("NexoR bundle: " .. tostring(target) .. " is a folder, not a module", 2)
	end
	local cached = results[target]
	if cached then
		return cached[1]
	end
	if running[target] then
		error("NexoR bundle: recursive require of " .. tostring(target), 2)
	end
	running[target] = true
	local value = factory(target, bundleRequire)
	running[target] = nil
	results[target] = { value }
	return value
end

-- >>> src/Assets.lua
define("Assets", function(script, require)
-- NexoR | Assets. URIs are tried in order; if all fail a text fallback is shown.
-- The second URI renders Decal ids that rbxassetid:// cannot display directly.
local function sources(id)
	return { "rbxassetid://" .. id, "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420" }
end

return {
	Logo = sources("82906697196242"),
	Texture = sources("103907037562759"),
}
end)

-- >>> src/Components/Badge.lua
define("Components.Badge", function(script, require)
-- NexoR | Components/Badge | Origin: original NexoR component.
local Base = require(script.Parent.Base)

-- options: Name, Text, Color (Color3), Style = "filled" | "outline"
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Name or ""
	local element = Base.create(ctx, container, derived, { kind = "Badge", controlWidth = 110 })
	local pill = Base.pill(ctx, element.Control, options.Text or "NEW", options.Color, options.Style ~= "outline")
	pill.Instance.AnchorPoint = Vector2.new(1, 0.5)
	pill.Instance.Position = UDim2.new(1, 0, 0.5, 0)
	function element:Set(text)
		pill:SetText(text)
	end
	function element:Get()
		return pill.Instance.Text
	end
	function element:SetColor(color, filled)
		pill:Paint(color, filled)
	end
	element.SearchExtra = function()
		return pill.Instance.Text
	end
	return element
end
end)

-- >>> src/Components/Base.lua
define("Components.Base", function(script, require)
-- NexoR | Components/Base | Origin: element-object pattern adapted from WindUI (re-implemented).
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Signal = require(Core.Signal)
local Maid = require(Core.Maid)
local Themes = require(Core.Themes)
local Tooltip = require(script.Parent.Tooltip)

local Base = {}

local Element = {}
Element.__index = Element

function Base.text(ctx, parent, text, key, size, color, font, order)
	local label = UI.label(ctx, {
		Size = UDim2.new(1, 0, 0, size + 4), AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = size, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = order, Parent = parent,
	}, color, font)
	if key then
		ctx.loc:Bind(label, "Text", key)
	else
		label.Text = tostring(text or "")
	end
	return label
end

-- Small rounded badge. color nil follows the theme accent.
function Base.pill(ctx, parent, text, color, filled)
	local label = Creator.new("TextLabel", {
		Name = "Badge", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 18),
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, Text = tostring(text), Parent = parent,
	})
	UI.padding(label, 0, 7)
	Creator.new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = label })
	local stroke = Creator.new("UIStroke", { Thickness = 1, Parent = label })
	local state = { color = color, filled = filled ~= false }
	local function pick(t)
		return state.color or t.Primary
	end
	ctx.theme:Bind(label, {
		BackgroundColor3 = pick,
		BackgroundTransparency = function()
			return state.filled and 0 or 0.86
		end,
		TextColor3 = function(t)
			local c = pick(t)
			return state.filled and Themes.TextOn(c) or c
		end,
		Font = "FontBold",
	})
	ctx.theme:Bind(stroke, { Color = pick, Transparency = function()
		return state.filled and 1 or 0.25
	end })
	local pill = { Instance = label }
	function pill:SetText(value)
		label.Text = tostring(value)
	end
	function pill:Paint(newColor, newFilled)
		state.color = newColor
		if newFilled ~= nil then
			state.filled = newFilled
		end
		ctx.theme:Refresh(label)
		ctx.theme:Refresh(stroke)
	end
	return pill
end

-- config: kind, class ("Frame"/"TextButton"), card (false = no background), controlWidth
function Base.create(ctx, container, options, config)
	local frame = Creator.new(config.class or "Frame", {
		Name = config.kind,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = options.LayoutOrder or container:NextOrder(),
	})
	if config.card == false then
		frame.BackgroundTransparency = 1
	else
		ctx.theme:Bind(frame, { BackgroundColor3 = "Element", BackgroundTransparency = "ElementTransparency" })
		UI.corner(ctx, frame)
		UI.stroke(ctx, frame)
		UI.padding(frame, 10, 12)
	end
	UI.list(frame, 8)

	local element = setmetatable({
		ctx = ctx, Container = container, Instance = frame, Options = options, Kind = config.kind,
		Changed = Signal.new(), Maid = Maid.new(), Locked = false, Visible = true, Filtered = false,
	}, Element)

	local width = config.controlWidth or 0
	if options.Name or options.NameKey or width > 0 then
		local header = Creator.new("Frame", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = frame })
		Creator.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), Parent = header })
		local column = Creator.new("Frame", { Name = "TextColumn", BackgroundTransparency = 1, Size = UDim2.new(1, width > 0 and -(width + 8) or 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = header })
		UI.list(column, 2)
		element.TitleLabel = Base.text(ctx, column, options.Name, options.NameKey, 14, "Text", "FontMedium", 1)
		if options.Description or options.DescriptionKey then
			element.DescriptionLabel = Base.text(ctx, column, options.Description, options.DescriptionKey, 12, "SubText", "Font", 2)
		end
		if not (options.Name or options.NameKey) then
			element.TitleLabel.Visible = false
		end
		if width > 0 then
			element.Control = Creator.new("Frame", { Name = "Control", BackgroundTransparency = 1, Size = UDim2.fromOffset(width, 28), LayoutOrder = 2, Parent = header })
		end
	end

	if options.Visible == false then
		element:SetVisible(false)
	end
	if options.Tooltip or options.TooltipKey then
		Tooltip.Attach(ctx, frame, function()
			return options.TooltipKey and ctx.loc:Translate(options.TooltipKey) or options.Tooltip
		end)
	end
	frame.Destroying:Connect(function()
		element:_cleanup()
	end)
	frame.Parent = container.Frame
	container:Add(element)
	ctx.window._elements[element] = true
	return element
end

function Element:SetTitle(text)
	if self.TitleLabel then
		self.ctx.loc:Unbind(self.TitleLabel)
		self.TitleLabel.Text = tostring(text)
		self.TitleLabel.Visible = tostring(text) ~= ""
	end
end

function Element:SetDescription(text)
	if self.DescriptionLabel then
		self.ctx.loc:Unbind(self.DescriptionLabel)
		self.DescriptionLabel.Text = tostring(text)
	end
end

function Element:SetVisible(value)
	self.Visible = value == true
	self.Instance.Visible = self.Visible and not self.Filtered
end

function Element:SetFiltered(value)
	self.Filtered = value
	self.Instance.Visible = self.Visible and not value
end

function Element:SetLocked(value)
	self.Locked = value == true
	local transparency = self.Locked and 0.55 or 0
	if self.TitleLabel then
		self.TitleLabel.TextTransparency = transparency
	end
	if self.DescriptionLabel then
		self.DescriptionLabel.TextTransparency = transparency
	end
	if self.OnLock then
		self.OnLock(self.Locked)
	end
end

function Element:OnChanged(fn)
	return self.Changed:Connect(fn)
end

function Element:SearchText()
	local text = self.TitleLabel and self.TitleLabel.Text or ""
	if self.DescriptionLabel then
		text = text .. " " .. self.DescriptionLabel.Text
	end
	if self.SearchExtra then
		text = text .. " " .. self.SearchExtra()
	end
	return string.lower(text)
end

function Element:_emit(...)
	UI.safe(self.Options.Callback, ...)
	self.Changed:Fire(...)
end

function Element:_cleanup()
	if self._dead then
		return
	end
	self._dead = true
	self.ctx.window._elements[self] = nil
	self.Maid:Clean()
	self.Changed:Destroy()
	local flag = self.Options.Flag
	if flag and self.ctx.window.Flags[flag] == self then
		self.ctx.window.Flags[flag] = nil
	end
	self.Container:Remove(self)
end

function Element:Destroy()
	self.Instance:Destroy()
	self:_cleanup()
end

return Base
end)

-- >>> src/Components/Button.lua
define("Components.Button", function(script, require)
-- NexoR | Components/Button | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)
local Base = require(script.Parent.Base)

-- options: Name, Description, ButtonText, Callback()
return function(ctx, container, options)
	local pillText = options.ButtonText or options.ButtonTextKey
	local element = Base.create(ctx, container, options, { kind = "Button", class = "TextButton", controlWidth = pillText and 80 or 20 })
	local frame = element.Instance
	local pill
	if pillText then
		pill = Creator.new("TextLabel", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 0, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Parent = element.Control })
		ctx.theme:Bind(pill, { BackgroundColor3 = "Primary", TextColor3 = "OnPrimary", Font = "FontBold" })
		UI.corner(ctx, pill)
		if options.ButtonTextKey then
			ctx.loc:Bind(pill, "Text", options.ButtonTextKey)
		else
			pill.Text = options.ButtonText
		end
	else
		local icon = Icons.Create(ctx, "chevronRight", 12, "Primary", element.Control)
		icon.Position = UDim2.fromOffset(4, 8)
	end
	UI.hover(ctx, frame, 0.35)
	frame.MouseEnter:Connect(function()
		ctx.anim:Play("ButtonHover", frame, { BackgroundColor3 = ctx.theme.Current.ElementHover })
		if pill then
			ctx.anim:Play("ButtonHover", pill, { BackgroundColor3 = ctx.theme.Current.Secondary })
		end
	end)
	frame.MouseLeave:Connect(function()
		ctx.anim:Play("ButtonHover", frame, { BackgroundColor3 = ctx.theme.Current.Element })
		if pill then
			ctx.anim:Play("ButtonHover", pill, { BackgroundColor3 = ctx.theme.Current.Primary })
		end
	end)
	function element:Fire()
		if self.Locked then
			return false
		end
		self:_emit()
		return true
	end
	frame.Activated:Connect(function()
		element:Fire()
	end)
	return element
end
end)

-- >>> src/Components/ColorPicker.lua
define("Components.ColorPicker", function(script, require)
-- NexoR | Components/ColorPicker | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local InputRouter = require(Core.InputRouter)
local Base = require(script.Parent.Base)

local function rainbow()
	local points = {}
	for i = 0, 6 do
		table.insert(points, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1)))
	end
	return ColorSequence.new(points)
end

local function fade(from, to)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, to) })
end

local function round(parent, radius)
	Creator.new("UICorner", { CornerRadius = radius or UDim.new(0, 6), Parent = parent })
end

-- options: Name, Default (Color3), Flag, Callback(Color3)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "ColorPicker", controlWidth = 44 })
	local color = typeof(options.Default) == "Color3" and options.Default or Color3.fromHex("FF6A00")
	local h, s, v = color:ToHSV()

	local swatch = Creator.new("TextButton", { Name = "Swatch", Size = UDim2.fromOffset(40, 24), Position = UDim2.fromOffset(4, 2), Parent = element.Control })
	round(swatch)
	UI.stroke(ctx, swatch)

	local panel = Creator.new("Frame", { Name = "Panel", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false, LayoutOrder = 2, Parent = element.Instance })
	UI.list(panel, 8)
	local area = Creator.new("TextButton", { Name = "Saturation", Size = UDim2.new(1, 0, 0, 110), LayoutOrder = 1, Parent = panel })
	round(area)
	local white = Creator.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = area })
	round(white)
	Creator.new("UIGradient", { Transparency = fade(0, 1), Parent = white })
	local black = Creator.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 2, Parent = area })
	round(black)
	Creator.new("UIGradient", { Transparency = fade(1, 0), Rotation = 90, Parent = black })
	local cursor = Creator.new("Frame", { Name = "Cursor", Size = UDim2.fromOffset(10, 10), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3, Parent = area })
	round(cursor, UDim.new(1, 0))
	Creator.new("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = cursor })

	local hue = Creator.new("TextButton", { Name = "Hue", Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = 2, Parent = panel })
	round(hue)
	Creator.new("UIGradient", { Color = rainbow(), Parent = hue })
	local marker = Creator.new("Frame", { Size = UDim2.fromOffset(4, 20), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2, Parent = hue })
	round(marker, UDim.new(1, 0))

	local hexBox = Creator.new("TextBox", { Name = "Hex", Size = UDim2.fromOffset(100, 28), TextSize = 13, LayoutOrder = 3, ClipsDescendants = true, Parent = panel })
	ctx.theme:Bind(hexBox, { BackgroundColor3 = "Panel", TextColor3 = "Text", Font = "FontMedium" })
	UI.corner(ctx, hexBox)
	UI.padding(hexBox, 0, 8)

	local function render()
		swatch.BackgroundColor3 = color
		area.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		cursor.Position = UDim2.fromScale(s, 1 - v)
		marker.Position = UDim2.new(h, 0, 0.5, 0)
		hexBox.Text = "#" .. string.upper(color:ToHex())
	end
	render()

	function element:Set(value, silent)
		if typeof(value) == "string" then
			local ok, parsed = pcall(Color3.fromHex, value)
			value = ok and parsed or nil
		end
		if typeof(value) ~= "Color3" or value:ToHex() == color:ToHex() then
			return
		end
		color = value
		h, s, v = value:ToHSV()
		render()
		if not silent then
			self:_emit(color)
		end
	end
	function element:Get()
		return color
	end

	local function draggable(target, update)
		target.InputBegan:Connect(function(input)
			if element.Locked or not InputRouter.isPointer(input) then
				return
			end
			local page = container.Page
			if page then
				page.ScrollingEnabled = false
			end
			local function move(position)
				update(position)
				local newColor = Color3.fromHSV(h, s, v)
				local changed = newColor:ToHex() ~= color:ToHex()
				color = newColor
				render()
				if changed then
					element:_emit(color)
				end
			end
			move(input.Position)
			ctx.input:Drag(input, move, function()
				if page then
					page.ScrollingEnabled = true
				end
			end)
		end)
	end
	local function ratio(value, start, size)
		return math.clamp((value - start) / math.max(size, 1), 0, 1)
	end
	draggable(area, function(position)
		s = ratio(position.X, area.AbsolutePosition.X, area.AbsoluteSize.X)
		v = 1 - ratio(position.Y, area.AbsolutePosition.Y, area.AbsoluteSize.Y)
	end)
	draggable(hue, function(position)
		h = ratio(position.X, hue.AbsolutePosition.X, hue.AbsoluteSize.X)
	end)
	swatch.Activated:Connect(function()
		if not element.Locked then
			panel.Visible = not panel.Visible
		end
	end)
	hexBox.FocusLost:Connect(function()
		if not element.Locked then
			element:Set(hexBox.Text)
		end
		render()
	end)
	element.OnLock = function(locked)
		if locked then
			panel.Visible = false
		end
	end
	return element
end
end)

-- >>> src/Components/Container.lua
define("Components.Container", function(script, require)
-- NexoR | Components/Container | Origin: tab/section container pattern adapted from WindUI (re-implemented).
local Container = {}
Container.__index = Container

function Container.new(ctx, frame, page)
	return setmetatable({ ctx = ctx, Frame = frame, Page = page, Elements = {}, _next = 0 }, Container)
end

-- Adds Create<Name>(options) to every tab and section.
function Container.Register(name, constructor)
	Container["Create" .. name] = function(self, options)
		options = options or {}
		local element = constructor(self.ctx, self, options)
		if options.Flag then
			self.ctx.window:_registerFlag(options.Flag, element)
		end
		return element
	end
end

function Container:NextOrder()
	self._next = self._next + 1
	return self._next
end

function Container:Add(element)
	table.insert(self.Elements, element)
end

function Container:Remove(element)
	local i = table.find(self.Elements, element)
	if i then
		table.remove(self.Elements, i)
	end
end

-- Shows only elements whose text contains query (lowercase). Returns true if anything matched.
function Container:Filter(query)
	local any = false
	for _, element in ipairs(self.Elements) do
		local match = query == "" or string.find(element:SearchText(), query, 1, true) ~= nil
		if element.Kind == "Section" then
			local inner = element:Filter(match and "" or query)
			match = match or inner
		end
		element:SetFiltered(not match)
		any = any or match
	end
	return any
end

return Container
end)

-- >>> src/Components/Dialog.lua
define("Components.Dialog", function(script, require)
-- NexoR | Components/Dialog | Origin: original NexoR component (Dialog and Confirm).
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)

local Dialog = {}

local function text(ctx, parent, order, value, key, args, size, color, font)
	local label = UI.label(ctx, { Size = UDim2.new(1, 0, 0, size + 4), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = size, LayoutOrder = order, Parent = parent }, color, font)
	if key then
		ctx.loc:Bind(label, "Text", key, table.unpack(args or {}))
	else
		label.Text = tostring(value or "")
	end
	return label
end

-- Shared by Dialog and Popup: a button row from { Name|NameKey, Style, Callback, CloseOnClick }.
function Dialog.Buttons(ctx, parent, specs, handle, order)
	local row = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = order, Parent = parent })
	Creator.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for index, spec in ipairs(specs) do
		local button = UI.button(ctx, { Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, TextSize = 13, LayoutOrder = index, Parent = row }, spec.Style)
		UI.padding(button, 0, 14)
		if spec.NameKey then
			ctx.loc:Bind(button, "Text", spec.NameKey)
		else
			button.Text = spec.Name or "OK"
		end
		button.Activated:Connect(function()
			if handle.Closed then
				return
			end
			if spec.CloseOnClick ~= false then
				handle.Close()
			end
			UI.safe(spec.Callback)
		end)
		table.insert(handle.Buttons, button)
	end
end

-- options: Title|TitleKey, Content|ContentKey (+ContentArgs), Buttons
function Dialog.Open(ctx, options)
	local anim = ctx.anim
	local backdrop = Creator.new("TextButton", { Name = "Dialog", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 20, Parent = ctx.overlay })
	local card = Creator.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, Active = true, Parent = backdrop })
	ctx.theme:Bind(card, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, card)
	UI.stroke(ctx, card)
	UI.padding(card, 16)
	UI.list(card, 10)
	local scale = Creator.new("UIScale", { Parent = card })

	local handle = { Instance = backdrop, Buttons = {}, Closed = false }
	function handle.Close()
		if handle.Closed then
			return
		end
		handle.Closed = true
		anim:Play("Popup", backdrop, { BackgroundTransparency = 1 })
		anim:Play("Popup", scale, { Scale = 1 - anim:Offset(0.1, "Popup") }, function()
			backdrop:Destroy()
		end)
	end
	handle.Title = text(ctx, card, 1, options.Title, options.TitleKey, nil, 16, "Text", "FontBold")
	if options.Content or options.ContentKey then
		handle.Content = text(ctx, card, 2, options.Content, options.ContentKey, options.ContentArgs, 13, "SubText", "Font")
	end
	Dialog.Buttons(ctx, card, options.Buttons or { { NameKey = "common.ok", Style = "primary" } }, handle, 3)

	scale.Scale = 1 - anim:Offset(0.1, "Popup")
	anim:Play("Popup", scale, { Scale = 1 })
	anim:Play("Popup", backdrop, { BackgroundTransparency = 0.45 })
	return handle
end

-- options: Title, Content, ConfirmText, CancelText, Danger, OnConfirm, OnCancel
function Dialog.Confirm(ctx, options)
	local specs = {
		{ Name = options.CancelText, NameKey = not options.CancelText and "common.cancel" or nil, Callback = options.OnCancel },
		{ Name = options.ConfirmText, NameKey = not options.ConfirmText and "common.confirm" or nil, Style = options.Danger and "danger" or "primary", Callback = options.OnConfirm },
	}
	local merged = table.clone(options)
	merged.Buttons = specs
	return Dialog.Open(ctx, merged)
end

return Dialog
end)

-- >>> src/Components/Dropdown.lua
define("Components.Dropdown", function(script, require)
-- NexoR | Components/Dropdown | Origin: original NexoR component (also powers MultiDropdown).
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)
local Base = require(script.Parent.Base)

local ROW = 30

-- option: string/number, or { Value, Label, LabelKey }
local function normalize(list)
	local items = {}
	for _, option in ipairs(list or {}) do
		if typeof(option) == "table" then
			table.insert(items, { Value = option.Value, Label = option.Label or tostring(option.Value), LabelKey = option.LabelKey })
		else
			table.insert(items, { Value = option, Label = tostring(option) })
		end
	end
	return items
end

-- options: Name, Options, Default, Max (multi), Flag, Callback(value | {values})
return function(ctx, container, options, multi)
	local items = normalize(options.Options)
	local element = Base.create(ctx, container, options, { kind = multi and "MultiDropdown" or "Dropdown", controlWidth = 150 })
	local selected, rows, open = {}, {}, false

	local selector = Creator.new("TextButton", { Name = "Selector", Size = UDim2.new(1, 0, 0, 28), Parent = element.Control })
	ctx.theme:Bind(selector, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, selector)
	UI.stroke(ctx, selector)
	local current = UI.label(ctx, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -28, 1, 0), TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, Parent = selector }, "Text", "Font")
	local arrowDown = Icons.Create(ctx, "chevron", 10, "SubText", selector)
	local arrowUp = Icons.Create(ctx, "chevronUp", 10, "SubText", selector)
	arrowDown.Position = UDim2.new(1, -18, 0.5, -5)
	arrowUp.Position = arrowDown.Position
	arrowUp.Visible = false

	local holder = Creator.new("Frame", { Name = "List", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, Visible = false, LayoutOrder = 2, Parent = element.Instance })
	local scroller = Creator.new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), Parent = holder })
	ctx.theme:Bind(scroller, { ScrollBarImageColor3 = "Border" })
	UI.list(scroller, 2)

	local function labelOf(item)
		return item.LabelKey and ctx.loc:Translate(item.LabelKey) or item.Label
	end
	local function find(value)
		for _, item in ipairs(items) do
			if item.Value == value then
				return item
			end
		end
		return nil
	end
	local function values()
		local out = {}
		for _, item in ipairs(items) do
			if selected[item.Value] then
				table.insert(out, item.Value)
			end
		end
		return out
	end
	local function paint()
		local names = {}
		for _, item in ipairs(items) do
			if selected[item.Value] then
				table.insert(names, labelOf(item))
			end
		end
		current.Text = #names > 0 and table.concat(names, ", ") or "—"
		for value, row in pairs(rows) do
			ctx.theme:Refresh(row.Button)
			row.Check.Visible = selected[value] == true
		end
	end
	local function height()
		return math.min(#items, 5) * (ROW + 2)
	end
	local function setOpen(state)
		open = state and not element.Locked
		arrowDown.Visible, arrowUp.Visible = not open, open
		if open then
			holder.Visible = true
			ctx.anim:Play("DropdownOpen", holder, { Size = UDim2.new(1, 0, 0, height()) })
		else
			ctx.anim:Play("DropdownOpen", holder, { Size = UDim2.new(1, 0, 0, 0) }, function()
				if not open then
					holder.Visible = false
				end
			end)
		end
	end
	local function choose(value)
		if element.Locked then
			return
		end
		if multi then
			if selected[value] then
				selected[value] = nil
			elseif not options.Max or #values() < options.Max then
				selected[value] = true
			else
				return
			end
			paint()
			element:_emit(values())
		else
			local changed = not selected[value]
			selected = { [value] = true }
			paint()
			setOpen(false)
			if changed then
				element:_emit(value)
			end
		end
	end
	local function build()
		for _, row in pairs(rows) do
			row.Button:Destroy()
		end
		rows = {}
		for index, item in ipairs(items) do
			local button = Creator.new("TextButton", { Name = "Option", Size = UDim2.new(1, -4, 0, ROW), LayoutOrder = index, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = scroller })
			UI.corner(ctx, button)
			ctx.theme:Bind(button, {
				BackgroundColor3 = function(t)
					return selected[item.Value] and t.ElementHover or t.Panel
				end,
				TextColor3 = function(t)
					return selected[item.Value] and t.Primary or t.Text
				end,
				Font = "Font",
			})
			ctx.loc:BindFn(button, function()
				button.Text = "   " .. labelOf(item)
			end)
			local check = Icons.Create(ctx, "dot", 12, "Primary", button)
			check.Position = UDim2.new(1, -20, 0.5, -6)
			button.Activated:Connect(function()
				choose(item.Value)
			end)
			rows[item.Value] = { Button = button, Check = check }
		end
		paint()
	end

	function element:Set(value, silent)
		local new = {}
		if multi then
			if value ~= nil and typeof(value) ~= "table" then
				return
			end
			if value then
				for _, v in ipairs(value) do
					if find(v) then
						new[v] = true
					end
				end
			end
		elseif value ~= nil then
			if not find(value) then
				return
			end
			new[value] = true
		end
		local same = true
		for key in pairs(new) do
			same = same and selected[key] == true
		end
		for key in pairs(selected) do
			same = same and new[key] == true
		end
		if same then
			return
		end
		selected = new
		paint()
		if not silent then
			self:_emit(self:Get())
		end
	end
	function element:Get()
		if multi then
			return values()
		end
		return values()[1]
	end
	function element:Refresh(newOptions)
		items = normalize(newOptions)
		for value in pairs(selected) do
			if not find(value) then
				selected[value] = nil
			end
		end
		build()
		if open then
			holder.Size = UDim2.new(1, 0, 0, height())
		end
	end
	function element:Open()
		setOpen(true)
	end
	function element:Close()
		setOpen(false)
	end
	element.OnLock = function(locked)
		if locked then
			setOpen(false)
		end
	end
	element.SearchExtra = function()
		return current.Text
	end
	selector.Activated:Connect(function()
		setOpen(not open)
	end)
	build()
	ctx.loc:BindFn(current, paint)
	if options.Default ~= nil then
		element:Set(options.Default, true)
	end
	return element
end
end)

-- >>> src/Components/InfoPanel.lua
define("Components.InfoPanel", function(script, require)
-- NexoR | Components/InfoPanel | Origin: original NexoR component.
local Creator = require(script.Parent.Parent.Core.Creator)
local UI = require(script.Parent.Parent.Core.UI)
local Base = require(script.Parent.Base)

-- options: Title/TitleKey, Items = { { Label|LabelKey, Value } or { "Label", "Value" } }
-- Value may be a function(loc) returning a string; it re-runs when the language changes.
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Title or options.Name
	derived.NameKey = options.TitleKey or options.NameKey
	local element = Base.create(ctx, container, derived, { kind = "InfoPanel" })
	local list = Creator.new("Frame", { Name = "Rows", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = element.Instance })
	UI.list(list, 4)
	local rows = {}

	local function show(row, value)
		row.Value = value
		ctx.loc:BindFn(row.ValueLabel, function(loc)
			row.ValueLabel.Text = typeof(value) == "function" and tostring(value(loc)) or tostring(value)
		end)
	end
	local function add(item, index)
		local name = item.LabelKey or item.Label or item[1]
		local value = item.Value
		if value == nil then
			value = item[2]
		end
		local frame = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = index, Parent = list })
		local label = UI.label(ctx, { Size = UDim2.new(0.45, -6, 0, 18), TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame }, "SubText", "Font")
		if item.LabelKey then
			ctx.loc:Bind(label, "Text", item.LabelKey)
		else
			label.Text = tostring(item.Label or item[1])
		end
		local valueLabel = UI.label(ctx, { Position = UDim2.fromScale(0.45, 0), Size = UDim2.new(0.55, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 13, TextWrapped = true, Parent = frame }, "Text", "FontMedium")
		local row = { Label = label, ValueLabel = valueLabel }
		rows[name] = row
		show(row, value == nil and "—" or value)
	end
	for index, item in ipairs(options.Items or {}) do
		add(item, index)
	end

	-- label: the Label or LabelKey used when creating the row.
	function element:SetItem(label, value)
		if rows[label] then
			show(rows[label], value)
			self.Changed:Fire(label, value)
		else
			local count = 0
			for _ in pairs(rows) do
				count = count + 1
			end
			add({ Label = label, Value = value }, count + 1)
		end
	end
	function element:Get(label)
		return rows[label] and rows[label].ValueLabel.Text
	end
	element.SearchExtra = function()
		local parts = {}
		for _, row in pairs(rows) do
			table.insert(parts, row.Label.Text .. " " .. row.ValueLabel.Text)
		end
		return table.concat(parts, " ")
	end
	return element
end
end)

-- >>> src/Components/Keybind.lua
define("Components.Keybind", function(script, require)
-- NexoR | Components/Keybind | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Base = require(script.Parent.Base)

local function toKeyCode(value)
	if typeof(value) == "EnumItem" then
		return value.EnumType == Enum.KeyCode and value or nil
	end
	if typeof(value) == "string" then
		local ok, item = pcall(function()
			return Enum.KeyCode[value]
		end)
		return ok and item or nil
	end
	return nil
end

-- options: Name, Default (KeyCode), Flag, Callback(key) on press, ChangedCallback(key) on rebind.
-- While listening: Escape cancels, Backspace clears the binding.
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Keybind", controlWidth = 100 })
	local key = toKeyCode(options.Default) or Enum.KeyCode.Unknown
	local listening = false
	local button = Creator.new("TextButton", { Size = UDim2.new(1, 0, 0, 28), TextSize = 12, Parent = element.Control })
	ctx.theme:Bind(button, { BackgroundColor3 = "Panel", TextColor3 = "Text", Font = "FontMedium" })
	UI.corner(ctx, button)
	local stroke = UI.stroke(ctx, button, function(t)
		return listening and t.Primary or t.Border
	end)

	local function render()
		if listening then
			button.Text = "…"
		else
			button.Text = key == Enum.KeyCode.Unknown and "—" or key.Name
		end
		ctx.theme:Refresh(stroke)
	end
	render()

	function element:Set(value, silent)
		local new = toKeyCode(value)
		if not new then
			return
		end
		local changed = new ~= key
		key = new
		render()
		if changed and not silent then
			UI.safe(options.ChangedCallback, key)
			self.Changed:Fire(key)
		end
	end
	function element:Get()
		return key
	end
	button.Activated:Connect(function()
		if element.Locked or listening then
			return
		end
		listening = true
		render()
		ctx.input:Capture(function(code)
			listening = false
			if code == Enum.KeyCode.Backspace then
				element:Set(Enum.KeyCode.Unknown)
			elseif code ~= Enum.KeyCode.Escape then
				element:Set(code)
			end
			render()
		end)
	end)
	element.Maid:Give(ctx.input:BindKey(function()
		return key
	end, function()
		if not element.Locked then
			UI.safe(options.Callback, key)
		end
	end))
	element.SearchExtra = function()
		return button.Text
	end
	return element
end
end)

-- >>> src/Components/Label.lua
define("Components.Label", function(script, require)
-- NexoR | Components/Label | Origin: original NexoR component.
local Base = require(script.Parent.Base)

-- options: Text or TextKey, Color
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Text or options.Name or ""
	derived.NameKey = options.TextKey or options.NameKey
	derived.Description, derived.DescriptionKey = nil, nil
	local element = Base.create(ctx, container, derived, { kind = "Label", card = false })
	element.TitleLabel.Visible = true
	ctx.theme:Bind(element.TitleLabel, { TextColor3 = function(t)
		return options.Color or t.SubText
	end })
	function element:Set(text)
		self:SetTitle(text)
		self.TitleLabel.Visible = true
	end
	function element:Get()
		return self.TitleLabel.Text
	end
	return element
end
end)

-- >>> src/Components/Loader.lua
define("Components.Loader", function(script, require)
-- NexoR | Components/Loader | Origin: original NexoR component.
local TweenService = game:GetService("TweenService")
local Creator = require(script.Parent.Parent.Core.Creator)
local Base = require(script.Parent.Base)

-- options: Name, Speed (turns per second), Color, Running (default true)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Loader", controlWidth = 28 })
	local ring = Creator.new("Frame", { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(4, 4), Parent = element.Control })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
	local stroke = Creator.new("UIStroke", { Thickness = 3, Parent = ring })
	ctx.theme:Bind(stroke, { Color = function(t)
		return options.Color or t.Primary
	end })
	local gradient = Creator.new("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Parent = stroke,
	})
	local duration = 1 / math.clamp(tonumber(options.Speed) or 1, 0.1, 5)
	local spin = TweenService:Create(gradient, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
	element.Running = false
	function element:Start()
		if not self.Running then
			self.Running = true
			ring.Visible = true
			gradient.Rotation = 0
			spin:Play()
		end
	end
	function element:Stop()
		self.Running = false
		spin:Cancel()
		ring.Visible = false
	end
	element.Maid:Give(function()
		spin:Cancel()
	end)
	if options.Running == false then
		ring.Visible = false
	else
		element:Start()
	end
	return element
end
end)

-- >>> src/Components/MultiDropdown.lua
define("Components.MultiDropdown", function(script, require)
-- NexoR | Components/MultiDropdown | Origin: original NexoR component.
local Dropdown = require(script.Parent.Dropdown)

return function(ctx, container, options)
	return Dropdown(ctx, container, options, true)
end
end)

-- >>> src/Components/Paragraph.lua
define("Components.Paragraph", function(script, require)
-- NexoR | Components/Paragraph | Origin: original NexoR component.
local Base = require(script.Parent.Base)

-- options: Title/TitleKey, Content/ContentKey, Code (monospace)
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Title or options.Name or ""
	derived.NameKey = options.TitleKey or options.NameKey
	derived.Description = options.Content or ""
	derived.DescriptionKey = options.ContentKey
	local element = Base.create(ctx, container, derived, { kind = "Paragraph" })
	element.TitleLabel.Visible = derived.Name ~= "" or derived.NameKey ~= nil
	if options.Code then
		ctx.theme:Bind(element.DescriptionLabel, { Font = function()
			return Enum.Font.Code
		end })
	end
	function element:Set(content)
		self:SetDescription(content)
	end
	function element:Get()
		return self.DescriptionLabel.Text
	end
	return element
end
end)

-- >>> src/Components/Popup.lua
define("Components.Popup", function(script, require)
-- NexoR | Components/Popup | Origin: original NexoR component. Non-blocking floating card.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)
local Dialog = require(script.Parent.Dialog)

local Popup = {}

-- options: Title, Content, Duration (seconds, optional), Buttons
function Popup.Open(ctx, options)
	local anim = ctx.anim
	local card = Creator.new("Frame", { Name = "Popup", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(280, 0), AutomaticSize = Enum.AutomaticSize.Y, Active = true, ZIndex = 10, Parent = ctx.overlay })
	ctx.theme:Bind(card, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, card)
	local stroke = UI.stroke(ctx, card, "Primary")
	UI.padding(card, 14)
	UI.list(card, 8)
	local scale = Creator.new("UIScale", { Parent = card })
	local handle = { Instance = card, Buttons = {}, Closed = false, Stroke = stroke }
	function handle.Close()
		if handle.Closed then
			return
		end
		handle.Closed = true
		anim:Play("Popup", scale, { Scale = 1 - anim:Offset(0.1, "Popup") }, function()
			card:Destroy()
		end)
	end
	local top = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1, Parent = card })
	local title = UI.label(ctx, { Size = UDim2.new(1, -28, 1, 0), TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Parent = top }, "Text", "FontBold")
	title.Text = tostring(options.Title or "")
	local close = Creator.new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 22), Position = UDim2.new(1, -24, 0, 0), Parent = top })
	local x = Icons.Create(ctx, "x", 10, "SubText", close)
	x.Position = UDim2.fromOffset(7, 6)
	close.Activated:Connect(handle.Close)
	handle.CloseButton = close
	if options.Content then
		local content = UI.label(ctx, { Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 13, LayoutOrder = 2, Parent = card }, "SubText", "Font")
		content.Text = tostring(options.Content)
	end
	if options.Buttons then
		Dialog.Buttons(ctx, card, options.Buttons, handle, 3)
	end
	scale.Scale = 1 - anim:Offset(0.1, "Popup")
	anim:Play("Popup", scale, { Scale = 1 })
	if typeof(options.Duration) == "number" and options.Duration > 0 then
		task.delay(options.Duration, handle.Close)
	end
	return handle
end

return Popup
end)

-- >>> src/Components/ProgressBar.lua
define("Components.ProgressBar", function(script, require)
-- NexoR | Components/ProgressBar | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Base = require(script.Parent.Base)

-- options: Name, Value, Max (default 100), Color, Callback(value)
return function(ctx, container, options)
	local max = tonumber(options.Max) or 100
	if max <= 0 then
		max = 100
	end
	local value = math.clamp(tonumber(options.Value) or 0, 0, max)
	local element = Base.create(ctx, container, options, { kind = "ProgressBar", controlWidth = 48 })
	local percent = UI.label(ctx, { Size = UDim2.fromScale(1, 1), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Parent = element.Control }, "SubText", "FontMedium")
	local track = Creator.new("Frame", { Name = "Track", Size = UDim2.new(1, 0, 0, 8), LayoutOrder = 2, Parent = element.Instance })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	ctx.theme:Bind(track, { BackgroundColor3 = "Border" })
	local fill = Creator.new("Frame", { Name = "Fill", Size = UDim2.fromScale(value / max, 1), Parent = track })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
	ctx.theme:Bind(fill, { BackgroundColor3 = function(t)
		return options.Color or t.Primary
	end })
	local function label()
		percent.Text = tostring(math.floor(value / max * 100 + 0.5)) .. "%"
	end
	label()
	function element:Set(newValue)
		if typeof(newValue) ~= "number" or newValue ~= newValue then
			return
		end
		newValue = math.clamp(newValue, 0, max)
		if newValue == value then
			return
		end
		value = newValue
		label()
		ctx.anim:Play("Element", fill, { Size = UDim2.fromScale(value / max, 1) })
		self:_emit(value)
	end
	function element:Get()
		return value
	end
	return element
end
end)

-- >>> src/Components/RadialMenu.lua
define("Components.RadialMenu", function(script, require)
-- NexoR | Components/RadialMenu | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)

local RadialMenu = {}
local MAX_ITEMS = 8

-- options: Items = { { Name|NameKey, Icon, Callback } } (1-8), Key (KeyCode), Radius
function RadialMenu.new(ctx, options)
	local anim = ctx.anim
	local radius = options.Radius or 100
	local items = options.Items or {}
	assert(#items >= 1, "RadialMenu needs at least one item")
	if #items > MAX_ITEMS then
		warn("[NexoR] RadialMenu shows only the first " .. MAX_ITEMS .. " items")
	end
	local backdrop = Creator.new("TextButton", { Name = "RadialMenu", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.55, Visible = false, ZIndex = 15, Parent = ctx.overlay })
	local wheel = Creator.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(radius * 2 + 70, radius * 2 + 70), Parent = backdrop })
	local scale = Creator.new("UIScale", { Parent = wheel })

	local menu = { IsOpen = false, Instance = backdrop, Buttons = {} }

	local function circle(size, position, parent)
		local button = Creator.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = position, Size = UDim2.fromOffset(size, size), Parent = parent })
		ctx.theme:Bind(button, { BackgroundColor3 = "Panel" })
		Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = button })
		UI.stroke(ctx, button)
		return button
	end

	local center = circle(46, UDim2.fromScale(0.5, 0.5), wheel)
	local x = Icons.Create(ctx, "x", 14, "Primary", center)
	x.Position = UDim2.fromOffset(16, 16)

	local count = math.min(#items, MAX_ITEMS)
	for index = 1, count do
		local item = items[index]
		local angle = -math.pi / 2 + (index - 1) * (2 * math.pi / count)
		local button = circle(66, UDim2.new(0.5, math.floor(math.cos(angle) * radius + 0.5), 0.5, math.floor(math.sin(angle) * radius + 0.5)), wheel)
		local icon = Icons.Create(ctx, item.Icon or "star", 18, "Primary", button)
		icon.Position = UDim2.new(0.5, -9, 0, 12)
		local label = UI.label(ctx, { Position = UDim2.new(0, 4, 0, 36), Size = UDim2.new(1, -8, 0, 16), TextSize = 11, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd, Parent = button }, "Text", "FontMedium")
		if item.NameKey then
			ctx.loc:Bind(label, "Text", item.NameKey)
		else
			label.Text = tostring(item.Name or index)
		end
		button.Activated:Connect(function()
			menu:Close()
			UI.safe(item.Callback, item)
		end)
		menu.Buttons[index] = button
	end

	function menu:Open()
		if self.IsOpen then
			return
		end
		self.IsOpen = true
		backdrop.Visible = true
		scale.Scale = 1 - anim:Offset(0.25, "Popup")
		anim:Play("Popup", scale, { Scale = 1 })
	end
	function menu:Close()
		if not self.IsOpen then
			return
		end
		self.IsOpen = false
		anim:Play("Popup", scale, { Scale = 1 - anim:Offset(0.25, "Popup") }, function()
			if not self.IsOpen then
				backdrop.Visible = false
			end
		end)
	end
	function menu:Toggle()
		if self.IsOpen then
			self:Close()
		else
			self:Open()
		end
	end
	local unbind
	if options.Key then
		unbind = ctx.input:BindKey(function()
			return options.Key
		end, function()
			menu:Toggle()
		end)
	end
	function menu:Destroy()
		if unbind then
			unbind()
			unbind = nil
		end
		backdrop:Destroy()
	end
	center.Activated:Connect(function()
		menu:Close()
	end)
	backdrop.Activated:Connect(function()
		menu:Close()
	end)
	menu.Center = center
	return menu
end

return RadialMenu
end)

-- >>> src/Components/Search.lua
define("Components.Search", function(script, require)
-- NexoR | Components/Search | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Base = require(script.Parent.Base)

-- options: Name, Items = {strings}, Placeholder, Limit (default 6), Callback(item)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Search" })
	local items = options.Items or {}
	local box = Creator.new("TextBox", { Size = UDim2.new(1, 0, 0, 30), TextSize = 13, PlaceholderText = options.Placeholder or "", LayoutOrder = 2, ClipsDescendants = true, Parent = element.Instance })
	ctx.theme:Bind(box, { BackgroundColor3 = "Panel", TextColor3 = "Text", PlaceholderColor3 = "SubText", Font = "Font" })
	UI.corner(ctx, box)
	UI.stroke(ctx, box)
	UI.padding(box, 0, 10)
	if not options.Placeholder then
		ctx.loc:Bind(box, "PlaceholderText", "common.search")
	end
	local results = Creator.new("Frame", { Name = "Results", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = element.Instance })
	UI.list(results, 2)

	function element:Search(query)
		query = string.lower(tostring(query or ""))
		local matches = {}
		if query ~= "" then
			for _, item in ipairs(items) do
				if string.find(string.lower(tostring(item)), query, 1, true) then
					table.insert(matches, item)
					if #matches >= (options.Limit or 6) then
						break
					end
				end
			end
		end
		return matches
	end
	local chosen
	local function clear()
		for _, child in ipairs(results:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
	end
	local function render()
		clear()
		if chosen == box.Text then
			return
		end
		chosen = nil
		for index, item in ipairs(element:Search(box.Text)) do
			local row = Creator.new("TextButton", { Size = UDim2.new(1, 0, 0, 28), Text = "   " .. tostring(item), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = index, Parent = results })
			ctx.theme:Bind(row, { BackgroundColor3 = "Panel", TextColor3 = "Text", Font = "Font" })
			UI.corner(ctx, row)
			row.Activated:Connect(function()
				chosen = tostring(item)
				box.Text = chosen
				clear()
				element:_emit(item)
			end)
		end
	end
	box:GetPropertyChangedSignal("Text"):Connect(render)
	function element:SetItems(list)
		items = list or {}
		render()
	end
	function element:Set(text)
		box.Text = tostring(text or "")
	end
	function element:Get()
		return box.Text
	end
	element.Box = box
	return element
end
end)

-- >>> src/Components/Section.lua
define("Components.Section", function(script, require)
-- NexoR | Components/Section | Origin: section container pattern adapted from WindUI (re-implemented).
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)
local Container = require(script.Parent.Container)

-- options: Name/NameKey, Collapsible, Collapsed. The returned section has every Create* method.
return function(ctx, container, options)
	local frame = Creator.new("Frame", { Name = "Section", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = options.LayoutOrder or container:NextOrder() })
	UI.list(frame, nil, nil, ctx)
	local header = Creator.new("TextButton", { Name = "Header", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 24), LayoutOrder = 0, Parent = frame })
	local title = UI.label(ctx, { Size = UDim2.new(1, -24, 1, 0), TextSize = 15, Parent = header }, "Light", "FontBold")
	if options.NameKey then
		ctx.loc:Bind(title, "Text", options.NameKey)
	else
		title.Text = options.Name or ""
	end
	local holder = Creator.new("Frame", { Name = "Holder", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1, Parent = frame })
	UI.list(holder, nil, nil, ctx)

	local section = Container.new(ctx, holder, container.Page)
	section.Instance = frame
	section.Kind = "Section"
	section.Options = options
	section.TitleLabel = title
	section.Visible, section.Filtered, section.Collapsed = true, false, false

	function section:SetVisible(value)
		self.Visible = value == true
		frame.Visible = self.Visible and not self.Filtered
	end
	function section:SetFiltered(value)
		self.Filtered = value
		frame.Visible = self.Visible and not value
	end
	function section:SearchText()
		return string.lower(title.Text)
	end
	local arrowDown, arrowRight
	function section:SetCollapsed(value)
		self.Collapsed = value == true
		holder.Visible = not self.Collapsed
		if arrowDown then
			arrowDown.Visible, arrowRight.Visible = not self.Collapsed, self.Collapsed
		end
	end
	function section:Destroy()
		frame:Destroy()
		for _, element in ipairs(table.clone(self.Elements)) do
			element:Destroy()
		end
		container:Remove(self)
	end
	if options.Collapsible then
		arrowDown = Icons.Create(ctx, "chevron", 12, "SubText", header)
		arrowRight = Icons.Create(ctx, "chevronRight", 12, "SubText", header)
		arrowDown.Position = UDim2.new(1, -18, 0.5, -6)
		arrowRight.Position = arrowDown.Position
		arrowRight.Visible = false
		header.Activated:Connect(function()
			section:SetCollapsed(not section.Collapsed)
		end)
	end
	frame.Parent = container.Frame
	container:Add(section)
	if options.Collapsed then
		section:SetCollapsed(true)
	end
	return section
end
end)

-- >>> src/Components/Separator.lua
define("Components.Separator", function(script, require)
-- NexoR | Components/Separator | Origin: original NexoR component.
local Creator = require(script.Parent.Parent.Core.Creator)
local Base = require(script.Parent.Base)

-- options: Text or TextKey (optional)
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Text or options.Name
	derived.NameKey = options.TextKey or options.NameKey
	local element = Base.create(ctx, container, derived, { kind = "Separator", card = false })
	if element.TitleLabel then
		element.TitleLabel.TextSize = 12
		ctx.theme:Bind(element.TitleLabel, { TextColor3 = "SubText" })
	end
	local line = Creator.new("Frame", { Name = "Line", Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 2, Parent = element.Instance })
	ctx.theme:Bind(line, { BackgroundColor3 = "Border" })
	return element
end
end)

-- >>> src/Components/Slider.lua
define("Components.Slider", function(script, require)
-- NexoR | Components/Slider | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local InputRouter = require(Core.InputRouter)
local Base = require(script.Parent.Base)

-- options: Name, Min, Max, Default, Increment, Suffix, ReleaseOnly, Flag, Callback(number)
-- ReleaseOnly calls Callback when the drag ends (useful for scaling the window itself).
return function(ctx, container, options)
	local min = tonumber(options.Min) or 0
	local max = tonumber(options.Max) or 100
	if max <= min then
		max = min + 1
	end
	local step = tonumber(options.Increment) or 1
	if step <= 0 then
		step = 1
	end
	local decimals, probe = 0, step
	while decimals < 4 and math.abs(probe - math.floor(probe + 0.5)) > 1e-7 do
		probe = probe * 10
		decimals = decimals + 1
	end
	local function snap(v)
		v = math.clamp(v, min, max)
		v = math.clamp(min + math.floor((v - min) / step + 0.5) * step, min, max)
		local factor = 10 ^ decimals
		return math.floor(v * factor + 0.5) / factor
	end
	local value = snap(tonumber(options.Default) or min)

	local element = Base.create(ctx, container, options, { kind = "Slider", controlWidth = 64 })
	local readout = UI.label(ctx, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13, Parent = element.Control }, "Primary", "FontBold")
	local hit = Creator.new("TextButton", { Name = "Hit", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 20), LayoutOrder = 2, Parent = element.Instance })
	local track = Creator.new("Frame", { Name = "Track", Size = UDim2.new(1, -14, 0, 6), Position = UDim2.new(0, 7, 0.5, -3), Parent = hit })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	ctx.theme:Bind(track, { BackgroundColor3 = "Border" })
	local fill = Creator.new("Frame", { Name = "Fill", Parent = track })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
	ctx.theme:Bind(fill, { BackgroundColor3 = "Primary" })
	local knob = Creator.new("Frame", { Name = "Knob", Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Parent = track })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })
	ctx.theme:Bind(knob, { BackgroundColor3 = "Light" })

	local function render()
		local alpha = (value - min) / (max - min)
		readout.Text = string.format("%." .. decimals .. "f", value) .. (options.Suffix or "")
		fill.Size = UDim2.new(alpha, 0, 1, 0)
		knob.Position = UDim2.new(alpha, 0, 0.5, 0)
	end
	render()

	function element:Set(newValue, silent)
		if typeof(newValue) ~= "number" or newValue ~= newValue then
			return
		end
		local snapped = snap(newValue)
		if snapped == value then
			return
		end
		value = snapped
		render()
		if not silent then
			self:_emit(value)
		end
	end
	function element:Get()
		return value
	end

	hit.InputBegan:Connect(function(input)
		if element.Locked or not InputRouter.isPointer(input) then
			return
		end
		local page = container.Page
		if page then
			page.ScrollingEnabled = false
		end
		local before = value
		local function fromX(x)
			local width = track.AbsoluteSize.X
			if width > 0 then
				element:Set(min + math.clamp((x - track.AbsolutePosition.X) / width, 0, 1) * (max - min), options.ReleaseOnly)
			end
		end
		fromX(input.Position.X)
		ctx.input:Drag(input, function(position)
			fromX(position.X)
		end, function()
			if page then
				page.ScrollingEnabled = true
			end
			if options.ReleaseOnly and value ~= before then
				element:_emit(value)
			end
		end)
	end)
	return element
end
end)

-- >>> src/Components/Textbox.lua
define("Components.Textbox", function(script, require)
-- NexoR | Components/Textbox | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Base = require(script.Parent.Base)

-- options: Name, Default, Placeholder, ClearOnFocus, Numeric, MaxLength, Flag, Callback(text, enterPressed)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Textbox", controlWidth = 150 })
	local box = Creator.new("TextBox", {
		Size = UDim2.new(1, 0, 0, 28), PlaceholderText = options.Placeholder or "",
		ClearTextOnFocus = options.ClearOnFocus == true, TextSize = 13, ClipsDescendants = true, Parent = element.Control,
	})
	ctx.theme:Bind(box, { BackgroundColor3 = "Panel", TextColor3 = "Text", PlaceholderColor3 = "SubText", Font = "Font" })
	UI.corner(ctx, box)
	UI.stroke(ctx, box)
	UI.padding(box, 0, 8)
	if options.PlaceholderKey then
		ctx.loc:Bind(box, "PlaceholderText", options.PlaceholderKey)
	end
	local value = ""

	local function clean(text)
		text = tostring(text)
		if options.Numeric and text ~= "" and not tonumber(text) then
			return nil
		end
		if options.MaxLength then
			local length = utf8.len(text)
			if length and length > options.MaxLength then
				text = string.sub(text, 1, utf8.offset(text, options.MaxLength + 1) - 1)
			end
		end
		return text
	end

	function element:Set(text, silent)
		if typeof(text) ~= "string" and typeof(text) ~= "number" then
			return
		end
		local cleaned = clean(text)
		if cleaned == nil then
			box.Text = value
			return
		end
		local changed = cleaned ~= value
		value = cleaned
		box.Text = value
		if changed and not silent then
			self:_emit(value, false)
		end
	end
	function element:Get()
		return value
	end
	box.FocusLost:Connect(function(enterPressed)
		local cleaned = not element.Locked and clean(box.Text) or nil
		if cleaned == nil then
			box.Text = value
			return
		end
		local changed = cleaned ~= value
		value = cleaned
		box.Text = value
		if changed or enterPressed then
			element:_emit(value, enterPressed == true)
		end
	end)
	element.OnLock = function(locked)
		box.TextEditable = not locked
	end
	element.Box = box
	element:Set(options.Default or "", true)
	return element
end
end)

-- >>> src/Components/Toggle.lua
define("Components.Toggle", function(script, require)
-- NexoR | Components/Toggle | Origin: original NexoR component.
local Creator = require(script.Parent.Parent.Core.Creator)
local Base = require(script.Parent.Base)

-- options: Name, Default, Flag, Callback(bool)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Toggle", class = "TextButton", controlWidth = 40 })
	local value = options.Default == true
	local track = Creator.new("Frame", { Name = "Track", Size = UDim2.fromOffset(40, 22), Position = UDim2.fromOffset(0, 3), Parent = element.Control })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	local knob = Creator.new("Frame", { Name = "Knob", Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(value and 21 or 3, 3), Parent = track })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })
	local function trackColor(t)
		return value and t.Primary or t.Border
	end
	local function knobColor(t)
		return value and t.OnPrimary or t.SubText
	end
	ctx.theme:Bind(track, { BackgroundColor3 = trackColor })
	ctx.theme:Bind(knob, { BackgroundColor3 = knobColor })

	function element:Set(newValue, silent)
		if typeof(newValue) ~= "boolean" or newValue == value then
			return
		end
		value = newValue
		local t = ctx.theme.Current
		ctx.anim:Play("Toggle", knob, { Position = UDim2.fromOffset(value and 21 or 3, 3), BackgroundColor3 = knobColor(t) })
		ctx.anim:Play("Toggle", track, { BackgroundColor3 = trackColor(t) })
		if not silent then
			self:_emit(value)
		end
	end
	function element:Get()
		return value
	end
	element.Instance.Activated:Connect(function()
		if not element.Locked then
			element:Set(not value)
		end
	end)
	return element
end
end)

-- >>> src/Components/Tooltip.lua
define("Components.Tooltip", function(script, require)
-- NexoR | Components/Tooltip | Origin: original NexoR module. Hover on PC, long press on touch.
local Creator = require(script.Parent.Parent.Core.Creator)
local UI = require(script.Parent.Parent.Core.UI)

local Tooltip = {}

local function surface(ctx)
	if ctx.tooltip and ctx.tooltip.Parent then
		return ctx.tooltip
	end
	local label = Creator.new("TextLabel", {
		Name = "Tooltip", Visible = false, AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0), TextSize = 12, BackgroundTransparency = 0, ZIndex = 50, Parent = ctx.overlay,
	})
	ctx.theme:Bind(label, { BackgroundColor3 = "Panel", TextColor3 = "Text", Font = "Font" })
	UI.padding(label, 6, 8)
	UI.corner(ctx, label)
	UI.stroke(ctx, label)
	ctx.tooltip = label
	return label
end

-- text: string or function returning a string ("" shows nothing).
function Tooltip.Attach(ctx, target, text)
	local token = 0
	local function hide()
		token = token + 1
		if ctx.tooltip and ctx.tooltipOwner == target then
			ctx.tooltip.Visible = false
		end
	end
	local function show(wait)
		token = token + 1
		local mine = token
		task.delay(wait, function()
			if mine ~= token or not target.Parent or ctx.window.Destroyed then
				return
			end
			local value = typeof(text) == "function" and text() or tostring(text)
			if value == "" then
				return
			end
			local label = surface(ctx)
			local position, size = target.AbsolutePosition, target.AbsoluteSize
			local y = position.Y + size.Y + 4
			if y + 30 > ctx.overlay.AbsoluteSize.Y then
				y = position.Y - 30
			end
			label.Text = value
			label.Position = UDim2.fromOffset(position.X + 8, y)
			label.Visible = true
			ctx.tooltipOwner = target
		end)
	end
	target.MouseEnter:Connect(function()
		show(0.4)
	end)
	target.MouseLeave:Connect(hide)
	target.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			show(0.5)
		end
	end)
	target.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			hide()
		end
	end)
	target.Destroying:Connect(hide)
end

return Tooltip
end)

-- >>> src/Config/AboutMe.lua
define("Config.AboutMe", function(script, require)
-- Dashboard "About Me & NexoR" section. Shown exactly as written (not translated).
return {
	Title = "About Me & NexoR",
	Content = table.concat({
		"Omartf14. Owner & Developer",
		"",
		"Experiencia & Proyectos",
		"",
		"Desarrollador independiente y creador de NoxeR. Enfocado en scripting, diseño de interfaces y desarrollo de proyectos propios.",
		"",
		"Experiencia:",
		"• Diseño de interfaces (UI).",
		"• Creación de scripts.",
		"• Lua / Luau.",
		"",
		"Proyectos:",
		"• Fundador y único desarrollador de NoxeR.",
		"• Creación de proyectos propios.",
		"• Desarrollo de interfaces personalizadas.",
		"• Sistemas personalizados.",
		"",
		"Actividad:",
		"• Pruebas y optimización.",
		"• Corrección de errores.",
		"• Mantenimiento de proyectos.",
		"",
		"Información:",
		"• Desarrollador de NoxeR.",
		"• Propietario de NoxeR: omartf14.",
	}, "\n"),
}
end)

-- >>> src/Config/Ranks.lua
define("Config.Ranks", function(script, require)
-- Rank assignment. Valid ranks: Owner, Admin, Tester, VIP, Premium, Member, No Member.
-- Players not listed here are "No Member". UserId is the reliable key; usernames can change.
-- This file only controls the badge. Check real permissions on the server.
return {
	ByUserId = {
		-- [123456789] = "Owner",
	},
	ByUsername = { -- lowercase usernames
		["omartf14"] = "Owner",
	},
}
end)

-- >>> src/Core/Animations.lua
define("Core.Animations", function(script, require)
-- NexoR | Core/Animations | Origin: original NexoR module (TweenService).
local TweenService = game:GetService("TweenService")
local Signal = require(script.Parent.Signal)

local Animations = {}

Animations.Types = {
	"WindowOpen", "WindowClose", "TabTransition", "ButtonHover", "ButtonClick",
	"Toggle", "DropdownOpen", "Notification", "Popup", "Element",
}
Animations.Styles = { "Linear", "Sine", "Quad", "Cubic", "Quart", "Quint", "Exponential", "Circular", "Back", "Bounce", "Elastic" }
Animations.Directions = { "In", "Out", "InOut" }

local DEFAULTS = {
	WindowOpen = { 0.32, "Quint", "Out" }, WindowClose = { 0.2, "Quint", "In" },
	TabTransition = { 0.2, "Quad", "Out" }, ButtonHover = { 0.12, "Quad", "Out" },
	ButtonClick = { 0.08, "Quad", "Out" }, Toggle = { 0.18, "Quint", "Out" },
	DropdownOpen = { 0.2, "Quint", "Out" }, Notification = { 0.3, "Back", "Out" },
	Popup = { 0.22, "Back", "Out" }, Element = { 0.18, "Quad", "Out" },
}

local function defaults()
	local out = {}
	for kind, d in pairs(DEFAULTS) do
		out[kind] = { Duration = d[1], Style = d[2], Direction = d[3], Enabled = true }
	end
	return out
end

local Animator = {}
Animator.__index = Animator

function Animations.new()
	return setmetatable({ Enabled = true, Intensity = 1, Settings = defaults(), Changed = Signal.new() }, Animator)
end

function Animator:IsEnabled(kind)
	local setting = self.Settings[kind]
	return self.Enabled and setting ~= nil and setting.Enabled and setting.Duration > 0
end

-- Travel distance or scale amount, multiplied by intensity (0 when that animation is off).
function Animator:Offset(amount, kind)
	if kind and not self:IsEnabled(kind) then
		return 0
	end
	return amount * self.Intensity
end

function Animator:Play(kind, instance, goals, onDone)
	if not self:IsEnabled(kind) then
		for property, value in pairs(goals) do
			instance[property] = value
		end
		if onDone then
			onDone()
		end
		return nil
	end
	local setting = self.Settings[kind]
	local info = TweenInfo.new(setting.Duration, Enum.EasingStyle[setting.Style], Enum.EasingDirection[setting.Direction])
	local tween = TweenService:Create(instance, info, goals)
	if onDone then
		tween.Completed:Connect(function(state)
			if state == Enum.PlaybackState.Completed then
				onDone()
			end
		end)
	end
	tween:Play()
	return tween
end

function Animator:Set(kind, field, value)
	local setting = self.Settings[kind]
	if not setting then
		return false
	end
	local valid = (field == "Duration" and typeof(value) == "number" and value >= 0 and value <= 2)
		or (field == "Style" and table.find(Animations.Styles, value) ~= nil)
		or (field == "Direction" and table.find(Animations.Directions, value) ~= nil)
		or (field == "Enabled" and typeof(value) == "boolean")
	if not valid then
		return false
	end
	setting[field] = value
	self.Changed:Fire()
	return true
end

function Animator:SetEnabled(value)
	self.Enabled = value == true
	self.Changed:Fire()
end

function Animator:SetIntensity(value)
	if typeof(value) == "number" then
		self.Intensity = math.clamp(value, 0, 2)
		self.Changed:Fire()
	end
end

function Animator:Reset()
	self.Enabled, self.Intensity, self.Settings = true, 1, defaults()
	self.Changed:Fire()
end

function Animator:Export()
	local settings = {}
	for kind, setting in pairs(self.Settings) do
		settings[kind] = table.clone(setting)
	end
	return { enabled = self.Enabled, intensity = self.Intensity, settings = settings }
end

function Animator:Import(data)
	if typeof(data) ~= "table" then
		return
	end
	if typeof(data.enabled) == "boolean" then
		self.Enabled = data.enabled
	end
	self:SetIntensity(data.intensity)
	if typeof(data.settings) == "table" then
		for kind, setting in pairs(data.settings) do
			if typeof(setting) == "table" then
				for field, value in pairs(setting) do
					self:Set(kind, field, value)
				end
			end
		end
	end
	self.Changed:Fire()
end

return Animations
end)

-- >>> src/Core/Configuration.lua
define("Core.Configuration", function(script, require)
-- NexoR | Core/Configuration | Origin: original NexoR module (flag idea from WindUI's config system).
-- Storage adapter: { Persistent = bool, Load() -> ok, jsonOrNil, Save(json) -> ok, err }
local HttpService = game:GetService("HttpService")

local Configuration = {}
local MAX_BYTES = 180000

function Configuration.MemoryStorage()
	local data
	return {
		Persistent = false,
		Load = function()
			return true, data
		end,
		Save = function(json)
			data = json
			return true
		end,
	}
end

-- Uses server/NexoRStorage.server.lua, which stores one entry per player in DataStoreService.
function Configuration.RemoteStorage(remote, namespace)
	local function call(action, payload)
		local ok, success, result = pcall(function()
			return remote:InvokeServer(action, namespace, payload)
		end)
		if not ok then
			return false, nil, tostring(success)
		end
		if success ~= true then
			return false, nil, tostring(result)
		end
		return true, result
	end
	return {
		Persistent = true,
		Load = function()
			local ok, data, err = call("load")
			return ok, data, err
		end,
		Save = function(json)
			local ok, _, err = call("save", json)
			return ok, err
		end,
	}
end

local function cleanName(name)
	if typeof(name) ~= "string" then
		return nil
	end
	name = name:match("^%s*(.-)%s*$")
	local length = utf8.len(name)
	if not length or length < 1 or length > 32 or name:find("%c") then
		return nil
	end
	return name
end

local Store = {}
Store.__index = Store

function Configuration.new(storage)
	return setmetatable({ Storage = storage or Configuration.MemoryStorage(), _root = nil }, Store)
end

local function emptyRoot()
	return { version = 1, autoLoad = true, profiles = {}, prefs = {} }
end

-- Returns nil, err when storage cannot be read, so saved data is never overwritten blindly.
function Store:Root()
	if self._root then
		return self._root
	end
	local ok, success, json, err = pcall(self.Storage.Load)
	if not ok or not success then
		return nil, tostring(not ok and success or err or "storage unavailable")
	end
	local root = emptyRoot()
	if typeof(json) == "string" and json ~= "" then
		local decoded, data = pcall(HttpService.JSONDecode, HttpService, json)
		if decoded and typeof(data) == "table" and typeof(data.profiles) == "table" then
			for name, profile in pairs(data.profiles) do
				if cleanName(name) and typeof(profile) == "table" then
					root.profiles[name] = profile
				end
			end
			root.default = typeof(data.default) == "string" and data.default or nil
			root.autoLoad = data.autoLoad ~= false
			root.prefs = typeof(data.prefs) == "table" and data.prefs or {}
		else
			warn("[NexoR] stored configuration is invalid and was ignored")
		end
	end
	self._root = root
	return root
end

function Store:_commit()
	local ok, json = pcall(HttpService.JSONEncode, HttpService, self._root)
	if not ok then
		return false, "could not encode configuration"
	end
	if #json > MAX_BYTES then
		return false, "configuration is too large"
	end
	local called, saved, err = pcall(self.Storage.Save, json)
	if not called or not saved then
		return false, tostring(not called and saved or err or "save failed")
	end
	return true
end

function Store:Save(name, data)
	name = cleanName(name)
	if not name or typeof(data) ~= "table" then
		return false, "invalid profile name or data"
	end
	local root, err = self:Root()
	if not root then
		return false, err
	end
	local previous = root.profiles[name]
	root.profiles[name] = data
	local ok, why = self:_commit()
	if not ok then
		root.profiles[name] = previous
	end
	return ok, why
end

function Store:Load(name)
	local root, err = self:Root()
	if not root then
		return nil, err
	end
	local profile = root.profiles[cleanName(name) or ""]
	if not profile then
		return nil, "profile not found"
	end
	local ok, copy = pcall(function()
		return HttpService:JSONDecode(HttpService:JSONEncode(profile))
	end)
	if not ok then
		return nil, "profile is corrupted"
	end
	return copy
end

function Store:Delete(name)
	name = cleanName(name)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	if not name or not root.profiles[name] then
		return false, "profile not found"
	end
	root.profiles[name] = nil
	if root.default == name then
		root.default = nil
	end
	return self:_commit()
end

function Store:Rename(old, new)
	old, new = cleanName(old), cleanName(new)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	if not old or not root.profiles[old] then
		return false, "profile not found"
	end
	if not new or root.profiles[new] then
		return false, "invalid or duplicate name"
	end
	root.profiles[new], root.profiles[old] = root.profiles[old], nil
	if root.default == old then
		root.default = new
	end
	return self:_commit()
end

function Store:List()
	local root = self:Root()
	local names = {}
	if root then
		for name in pairs(root.profiles) do
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

function Store:SetDefault(name)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	if name ~= nil and not root.profiles[name] then
		return false, "profile not found"
	end
	root.default = name
	return self:_commit()
end

function Store:GetDefault()
	local root = self:Root()
	return root and root.default
end

function Store:SetAutoLoad(value)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	root.autoLoad = value == true
	return self:_commit()
end

function Store:GetAutoLoad()
	local root = self:Root()
	return not root or root.autoLoad
end

function Store:SetPreference(key, value)
	local root, err = self:Root()
	if not root then
		return false, err
	end
	root.prefs[key] = value
	return self:_commit()
end

function Store:GetPreference(key)
	local root = self:Root()
	return root and root.prefs[key]
end

return Configuration
end)

-- >>> src/Core/Creator.lua
define("Core.Creator", function(script, require)
-- NexoR | Core/Creator | Origin: pattern adapted from WindUI's Creator.New and per-class defaults (re-implemented).
local Creator = {}

local DEFAULTS = {
	Frame = { BorderSizePixel = 0 },
	CanvasGroup = { BorderSizePixel = 0 },
	ScrollingFrame = {
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	},
	TextLabel = { BorderSizePixel = 0, BackgroundTransparency = 1, Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left },
	TextButton = { BorderSizePixel = 0, AutoButtonColor = false, Text = "", TextSize = 14 },
	TextBox = { BorderSizePixel = 0, ClearTextOnFocus = false, Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left },
	ImageLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
	UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
	UIStroke = { ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
	ScreenGui = { ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling },
}

function Creator.new(className, props, children)
	local instance = Instance.new(className)
	for key, value in pairs(DEFAULTS[className] or {}) do
		instance[key] = value
	end
	local parent
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

return Creator
end)

-- >>> src/Core/Icons.lua
define("Core.Icons", function(script, require)
-- NexoR | Core/Icons | Origin: original NexoR module. Icons are drawn with frames (no asset ids).
local Creator = require(script.Parent.Creator)

local Icons = {}

-- Shapes on a 16x16 grid: { x, y, w, h, corner(0..0.5), rotation, outline }
local SHAPES = {
	home = { { 7, 2, 2, 2 }, { 5, 4, 6, 2 }, { 3, 6, 10, 2 }, { 4, 8, 8, 7, 0.1, 0, true }, { 7, 11, 2, 4 } },
	grid = { { 1.5, 1.5, 5, 5, 0.2, 0, true }, { 9.5, 1.5, 5, 5, 0.2 }, { 1.5, 9.5, 5, 5, 0.2, 0, true }, { 9.5, 9.5, 5, 5, 0.2, 0, true } },
	sliders = { { 1, 3, 14, 1.4 }, { 1, 7.3, 14, 1.4 }, { 1, 11.6, 14, 1.4 }, { 9, 1.7, 4, 4, 0.5 }, { 3, 6, 4, 4, 0.5 }, { 8, 10.3, 4, 4, 0.5 } },
	palette = { { 1.5, 1.5, 13, 13, 0.5, 0, true }, { 4, 4, 3, 3, 0.5 }, { 9, 4, 3, 3, 0.5 }, { 9, 9, 3, 3, 0.5 } },
	motion = { { 1, 4, 5, 1.4, 0.5 }, { 0, 7.3, 5, 1.4, 0.5 }, { 2, 10.6, 4, 1.4, 0.5 }, { 7.5, 4, 8, 8, 0.5 } },
	phone = { { 4, 1, 8, 14, 0.2, 0, true }, { 6.5, 11.8, 3, 1.4, 0.5 } },
	save = { { 2, 2, 12, 12, 0.15, 0, true }, { 5, 2, 6, 4 }, { 4.5, 8.5, 7, 5.5, 0.1, 0, true } },
	bell = { { 4, 3, 8, 9, 0.45 }, { 2, 10.5, 12, 1.8, 0.5 }, { 6.5, 12.8, 3, 2.6, 0.5 }, { 7.1, 1, 1.8, 3, 0.5 } },
	gear = { { 4, 4, 8, 8, 0.5, 0, true }, { 7, 0.5, 2, 3 }, { 7, 12.5, 2, 3 }, { 0.5, 7, 3, 2 }, { 12.5, 7, 3, 2 }, { 2.4, 2.4, 2.4, 2.4, 0.3 }, { 11.2, 2.4, 2.4, 2.4, 0.3 }, { 2.4, 11.2, 2.4, 2.4, 0.3 }, { 11.2, 11.2, 2.4, 2.4, 0.3 } },
	info = { { 1.5, 1.5, 13, 13, 0.5, 0, true }, { 7, 4.2, 2, 2, 0.5 }, { 7, 7.2, 2, 5, 0.3 } },
	search = { { 2, 2, 9, 9, 0.5, 0, true }, { 9.6, 9.6, 2.6, 2.6, 0.5 }, { 11.4, 11.4, 2.8, 2.8, 0.5 } },
	x = { { 2, 7.2, 12, 1.6, 0.5, 45 }, { 2, 7.2, 12, 1.6, 0.5, -45 } },
	minus = { { 2, 7.2, 12, 1.6, 0.5 } },
	check = { { 1.6, 8.6, 6, 1.8, 0.5, 45 }, { 4.8, 7, 10.6, 1.8, 0.5, -50 } },
	chevron = { { 3, 5, 10, 2 }, { 5, 7, 6, 2 }, { 7, 9, 2, 2 } },
	chevronUp = { { 7, 5, 2, 2 }, { 5, 7, 6, 2 }, { 3, 9, 10, 2 } },
	chevronRight = { { 5, 3, 2, 10 }, { 7, 5, 2, 6 }, { 9, 7, 2, 2 } },
	dot = { { 4.5, 4.5, 7, 7, 0.5 } },
	star = { { 7, 2, 2, 12, 0.5 }, { 2, 7, 12, 2, 0.5 }, { 5, 5, 6, 6, 0.5 } },
}

local function rotated(shapes)
	for _, shape in ipairs(shapes) do
		if shape[6] and shape[6] ~= 0 then
			return true
		end
	end
	return false
end

function Icons.Has(name)
	return SHAPES[name] ~= nil
end

-- color: theme key string or function(theme). Strings starting with rbx are used as images.
function Icons.Create(ctx, name, size, color, parent)
	local theme = ctx.theme
	local isImage = typeof(name) == "string" and name:sub(1, 3) == "rbx"
	local shapes = not isImage and (SHAPES[name] or SHAPES.star)
	-- Roblox does not clip rotated objects in scroll areas, but it does clip a CanvasGroup.
	local class = (shapes and rotated(shapes)) and "CanvasGroup" or "Frame"
	local holder = Creator.new(class, { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), Parent = parent })
	local parts = {}
	if isImage then
		local image = Creator.new("ImageLabel", { Size = UDim2.fromScale(1, 1), Image = name, ScaleType = Enum.ScaleType.Fit, Parent = holder })
		theme:Bind(image, { ImageColor3 = color })
		parts[1] = image
		return holder, parts
	end
	for _, s in ipairs(shapes) do
		local part = Creator.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((s[1] + s[3] / 2) / 16, (s[2] + s[4] / 2) / 16),
			Size = UDim2.fromScale(s[3] / 16, s[4] / 16),
			Rotation = s[6] or 0,
			Parent = holder,
		})
		Creator.new("UICorner", { CornerRadius = UDim.new(s[5] or 0, 0), Parent = part })
		if s[7] then
			part.BackgroundTransparency = 1
			local stroke = Creator.new("UIStroke", { Thickness = 1.4, Parent = part })
			theme:Bind(stroke, { Color = color })
			table.insert(parts, stroke)
		else
			theme:Bind(part, { BackgroundColor3 = color })
			table.insert(parts, part)
		end
	end
	return holder, parts
end

function Icons.Refresh(ctx, parts)
	for _, part in ipairs(parts) do
		ctx.theme:Refresh(part)
	end
end

return Icons
end)

-- >>> src/Core/InputRouter.lua
define("Core.InputRouter", function(script, require)
-- NexoR | Core/InputRouter | Origin: original NexoR module.
-- One set of UserInputService connections per window: drags, hotkeys and key capture share them.
local UserInputService = game:GetService("UserInputService")

local Router = {}
Router.__index = Router

function Router.new(maid)
	local self = setmetatable({ _keys = {}, _drag = nil, _capture = nil }, Router)
	maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
		self:_began(input, processed)
	end))
	maid:Give(UserInputService.InputChanged:Connect(function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
		if input == drag.input or (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then
			drag.move(input.Position)
		end
	end))
	maid:Give(UserInputService.InputEnded:Connect(function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
		if input == drag.input or (mouse and input.UserInputType == Enum.UserInputType.MouseButton1) then
			self._drag = nil
			if drag.stop then
				drag.stop(input.Position)
			end
		end
	end))
	return self
end

function Router.isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Router:Drag(input, move, stop)
	self._drag = { input = input, move = move, stop = stop }
end

function Router:_began(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if self._capture then
		local capture = self._capture
		self._capture = nil
		capture(input.KeyCode)
		return
	end
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	for _, binding in ipairs(table.clone(self._keys)) do
		local key = binding.get()
		if key and key ~= Enum.KeyCode.Unknown and input.KeyCode == key then
			task.spawn(binding.fn)
		end
	end
end

-- get() returns the KeyCode to listen for. Returns an unbind function.
function Router:BindKey(get, fn)
	local binding = { get = get, fn = fn }
	table.insert(self._keys, binding)
	return function()
		local i = table.find(self._keys, binding)
		if i then
			table.remove(self._keys, i)
		end
	end
end

function Router:Capture(fn)
	self._capture = fn
end

return Router
end)

-- >>> src/Core/Localization.lua
define("Core.Localization", function(script, require)
-- NexoR | Core/Localization | Origin: original NexoR module.
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local Signal = require(script.Parent.Signal)

local Localization = {}
Localization.Languages = { "en", "es", "pt", "fr", "de", "it", "ru", "ja", "ko", "zh" }
Localization.Names = {
	en = "English", es = "Español", pt = "Português", fr = "Français", de = "Deutsch",
	it = "Italiano", ru = "Русский", ja = "日本語", ko = "한국어", zh = "中文",
}

local dictionaries = {}
for _, code in ipairs(Localization.Languages) do
	dictionaries[code] = require(script.Parent.Parent.Locales[code])
end
Localization.Dictionaries = dictionaries

-- Add or replace strings for one language (used for developer keys).
function Localization.AddTranslations(code, entries)
	assert(dictionaries[code], "unsupported language code: " .. tostring(code))
	local merged = table.clone(dictionaries[code])
	for key, text in pairs(entries) do
		merged[key] = text
	end
	dictionaries[code] = merged
end

function Localization.CodeFromLocale(localeId)
	if typeof(localeId) ~= "string" then
		return nil
	end
	local code = string.lower(localeId):match("^(%a%a)")
	return code and dictionaries[code] and code or nil
end

function Localization.DetectLocale()
	local player = Players.LocalPlayer
	if player then
		local ok, locale = pcall(function()
			return player.LocaleId
		end)
		if ok and typeof(locale) == "string" and locale ~= "" then
			return locale
		end
	end
	local ok, locale = pcall(function()
		return LocalizationService.RobloxLocaleId
	end)
	return ok and locale or "en-us"
end

local Manager = {}
Manager.__index = Manager

function Localization.new(preference)
	local self = setmetatable({ Preference = "auto", Language = "en", Changed = Signal.new(), _bound = {}, _watched = {} }, Manager)
	if preference and preference ~= "auto" and dictionaries[preference] then
		self.Preference = preference
		self.Language = preference
	else
		self.Language = Localization.CodeFromLocale(Localization.DetectLocale()) or "en"
	end
	return self
end

function Manager:SetLanguage(preference)
	if preference ~= "auto" and not dictionaries[preference] then
		return false
	end
	self.Preference = preference
	if preference == "auto" then
		self.Language = Localization.CodeFromLocale(Localization.DetectLocale()) or "en"
	else
		self.Language = preference
	end
	for _, update in pairs(table.clone(self._bound)) do
		update()
	end
	self.Changed:Fire(self.Language)
	return true
end

-- The central Translate function. Missing keys fall back to English, then to the key itself.
function Manager:Translate(key, ...)
	local text = dictionaries[self.Language][key] or dictionaries.en[key] or key
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, text, ...)
		return ok and formatted or text
	end
	return text
end

-- Run fn(self) now and again whenever the language changes.
function Manager:BindFn(instance, fn)
	if not self._watched[instance] then
		self._watched[instance] = true
		instance.Destroying:Connect(function()
			self._bound[instance] = nil
			self._watched[instance] = nil
		end)
	end
	local function update()
		fn(self)
	end
	self._bound[instance] = update
	update()
end

function Manager:Bind(instance, property, key, ...)
	local args = table.pack(...)
	self:BindFn(instance, function(loc)
		instance[property] = loc:Translate(key, table.unpack(args, 1, args.n))
	end)
end

function Manager:Unbind(instance)
	self._bound[instance] = nil
end

return Localization
end)

-- >>> src/Core/Maid.lua
define("Core.Maid", function(script, require)
-- NexoR | Core/Maid | Origin: pattern adapted from WindUI's AddSignal/DisconnectAll (re-implemented).
local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _tasks = {} }, Maid)
end

function Maid:Give(item)
	table.insert(self._tasks, item)
	return item
end

local function dispose(item)
	local kind = typeof(item)
	if kind == "RBXScriptConnection" then
		item:Disconnect()
	elseif kind == "Instance" then
		item:Destroy()
	elseif kind == "function" then
		item()
	elseif kind == "thread" then
		task.cancel(item)
	elseif kind == "table" then
		if item.Disconnect then
			item:Disconnect()
		elseif item.Destroy then
			item:Destroy()
		end
	end
end

function Maid:Clean()
	local tasks = self._tasks
	self._tasks = {}
	for i = #tasks, 1, -1 do
		local ok, err = pcall(dispose, tasks[i])
		if not ok then
			warn("[NexoR] cleanup error: " .. tostring(err))
		end
	end
end

return Maid
end)

-- >>> src/Core/Navigation.lua
define("Core.Navigation", function(script, require)
-- NexoR | Core/Navigation | Origin: original NexoR module (sidebar tabs and pages).
local Creator = require(script.Parent.Creator)
local UI = require(script.Parent.UI)
local Icons = require(script.Parent.Icons)
local Signal = require(script.Parent.Signal)
local Container = require(script.Parent.Parent.Components.Container)
local Tooltip = require(script.Parent.Parent.Components.Tooltip)

local Navigation = {}
Navigation.__index = Navigation

function Navigation.new(ctx, sidebar, content)
	return setmetatable({
		ctx = ctx, sidebar = sidebar, content = content,
		Tabs = {}, ById = {}, Current = nil, Compact = false, Touch = false, Query = "", Changed = Signal.new(),
	}, Navigation)
end

local function iconPosition(compact)
	if compact then
		return UDim2.new(0.5, -8, 0.5, -8)
	end
	return UDim2.new(0, 12, 0.5, -8)
end

function Navigation:AddTab(definition)
	local ctx, theme = self.ctx, self.ctx.theme
	local order = definition.Order or (#self.Tabs + 1)
	local tab

	local function selected()
		return tab ~= nil and self.Current == tab
	end
	local button = Creator.new("TextButton", { Name = definition.Id, Size = UDim2.new(1, 0, 0, self.Touch and 42 or 35), LayoutOrder = order, Parent = self.sidebar })
	theme:Bind(button, { BackgroundColor3 = "Primary", BackgroundTransparency = function()
		return selected() and 0.86 or 1
	end })
	UI.corner(ctx, button)
	local indicator = Creator.new("Frame", { Name = "Indicator", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 0), Parent = button })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = indicator })
	theme:Bind(indicator, { BackgroundColor3 = "Primary" })
	local icon, parts = Icons.Create(ctx, definition.Icon or "star", 16, function(t)
		return selected() and t.Primary or t.SubText
	end, button)
	icon.Position = iconPosition(self.Compact)
	local label = Creator.new("TextLabel", { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -42, 1, 0), TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Visible = not self.Compact, Parent = button })
	theme:Bind(label, {
		TextColor3 = function(t)
			return selected() and t.Text or t.SubText
		end,
		Font = "FontMedium",
	})

	local page = Creator.new("ScrollingFrame", { Name = definition.Id, Size = UDim2.fromScale(1, 1), Visible = false, Parent = self.content })
	theme:Bind(page, { ScrollBarImageColor3 = "Border" })
	UI.padding(page, 12, 14, 16, 12)
	UI.list(page, nil, nil, ctx)

	tab = Container.new(ctx, page, page)
	tab.Id, tab.Name, tab.Button, tab.Label = definition.Id, definition.Name, button, label
	tab.Icon, tab.IconParts, tab.Indicator = icon, parts, indicator
	tab.Title = UI.label(ctx, { Size = UDim2.new(1, 0, 0, 24), TextSize = 19, LayoutOrder = -1000, Parent = page }, "Text", "FontBold")
	tab.NoResults = UI.label(ctx, { Size = UDim2.new(1, 0, 0, 24), TextSize = 13, LayoutOrder = 100000, Visible = false, Parent = page }, "SubText", "Font")
	ctx.loc:Bind(tab.NoResults, "Text", "window.noResults")
	if definition.NameKey then
		ctx.loc:Bind(label, "Text", definition.NameKey)
		ctx.loc:Bind(tab.Title, "Text", definition.NameKey)
	else
		label.Text, tab.Title.Text = definition.Name, definition.Name
	end
	Tooltip.Attach(ctx, button, function()
		return self.Compact and label.Text or ""
	end)
	function tab.Select()
		self:Select(tab)
	end
	button.Activated:Connect(function()
		self:Select(tab)
	end)

	table.insert(self.Tabs, tab)
	self.ById[definition.Id] = tab
	if not self.Current then
		self:Select(tab)
	end
	return tab
end

function Navigation:_paint(tab)
	local ctx = self.ctx
	ctx.theme:Refresh(tab.Button)
	ctx.theme:Refresh(tab.Label)
	Icons.Refresh(ctx, tab.IconParts)
	ctx.anim:Play("TabTransition", tab.Indicator, { Size = UDim2.fromOffset(3, self.Current == tab and 18 or 0) })
end

function Navigation:Select(tab)
	if self.Current == tab then
		return
	end
	local previous = self.Current
	self.Current = tab
	if previous then
		previous.Page.Visible = false
		self:_paint(previous)
	end
	tab.Page.Visible = true
	tab.Page.Position = UDim2.fromOffset(0, self.ctx.anim:Offset(14, "TabTransition"))
	self.ctx.anim:Play("TabTransition", tab.Page, { Position = UDim2.new(0, 0, 0, 0) })
	self:_paint(tab)
	if self.Query ~= "" then
		self:Filter(self.Query)
	end
	self.Changed:Fire(tab)
end

function Navigation:SetCompact(compact)
	self.Compact = compact
	for _, tab in ipairs(self.Tabs) do
		tab.Label.Visible = not compact
		tab.Icon.Position = iconPosition(compact)
	end
end

function Navigation:SetTouch(touch)
	self.Touch = touch
	for _, tab in ipairs(self.Tabs) do
		tab.Button.Size = UDim2.new(1, 0, 0, touch and 42 or 35)
	end
end

function Navigation:Filter(query)
	self.Query = string.lower(query or "")
	local tab = self.Current
	if not tab then
		return
	end
	local any = tab:Filter(self.Query)
	tab.NoResults.Visible = not any and self.Query ~= ""
end

return Navigation
end)

-- >>> src/Core/Notifications.lua
define("Core.Notifications", function(script, require)
-- NexoR | Core/Notifications | Origin: original NexoR module.
local Creator = require(script.Parent.Creator)
local Signal = require(script.Parent.Signal)
local UI = require(script.Parent.UI)

local Notifications = {}
Notifications.Types = { "Success", "Error", "Warning", "Info", "Custom" }
Notifications.Positions = { "TopRight", "TopLeft", "BottomRight", "BottomLeft" }
local MAX_VISIBLE = 5
local WIDTH = 280

local Center = {}
Center.__index = Center

function Notifications.new(ctx, gui)
	local self = setmetatable({
		ctx = ctx, gui = gui, holders = {}, active = {}, History = {}, Changed = Signal.new(),
		Prefs = { enabled = true, position = "BottomRight", duration = 4 },
	}, Center)
	for _, position in ipairs(Notifications.Positions) do
		local top, right = position:sub(1, 3) == "Top", position:sub(-5) == "Right"
		local holder = Creator.new("Frame", {
			Name = "Notifications" .. position,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(right and 1 or 0, top and 0 or 1),
			Position = UDim2.new(right and 1 or 0, right and -12 or 12, top and 0 or 1, top and 12 or -12),
			Size = UDim2.new(0, WIDTH, 1, -24),
			Parent = gui,
		})
		Creator.new("UIListLayout", {
			Padding = UDim.new(0, 8),
			VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom,
			Parent = holder,
		})
		self.holders[position] = holder
		self.active[position] = {}
	end
	return self
end

function Center:SetPreference(key, value)
	if key == "enabled" and typeof(value) == "boolean" then
		self.Prefs.enabled = value
	elseif key == "position" and table.find(Notifications.Positions, value) then
		self.Prefs.position = value
	elseif key == "duration" and typeof(value) == "number" and value >= 0 and value <= 60 then
		self.Prefs.duration = value
	end
end

function Center:Push(options)
	options = options or {}
	local ctx, theme, anim = self.ctx, self.ctx.theme, self.ctx.anim
	local kind = table.find(Notifications.Types, options.Type) and options.Type or "Info"
	local entry = { Type = kind, Title = tostring(options.Title or kind), Description = tostring(options.Description or ""), Time = os.time() }
	table.insert(self.History, 1, entry)
	self.History[31] = nil
	self.Changed:Fire()
	if not self.Prefs.enabled and not options.Force then
		return nil
	end

	local position = table.find(Notifications.Positions, options.Position) and options.Position or self.Prefs.position
	local duration = typeof(options.Duration) == "number" and math.max(0, options.Duration) or self.Prefs.duration
	local accent = function(t)
		if typeof(options.Color) == "Color3" then
			return options.Color
		end
		return t[kind == "Custom" and "Primary" or kind]
	end

	self._order = (self._order or 0) + 1
	local slot = Creator.new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self._order, Parent = self.holders[position],
	})
	-- A plain Frame (slides in and out); CanvasGroup with AutomaticSize is avoided on purpose.
	local card = Creator.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = slot })
	theme:Bind(card, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, card)
	UI.stroke(ctx, card)
	local bar = Creator.new("Frame", { Position = UDim2.fromOffset(5, 8), Size = UDim2.new(0, 3, 1, -16), Parent = card })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = bar })
	theme:Bind(bar, { BackgroundColor3 = accent })
	local body = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = card })
	UI.padding(body, 10, 34, 12, options.Icon and 40 or 14)
	UI.list(body, 2)
	if options.Icon then
		local Icons = require(script.Parent.Icons)
		local icon = Icons.Create(ctx, options.Icon, 18, accent, card)
		icon.Position = UDim2.fromOffset(14, 12)
	end
	local title = UI.label(ctx, { Text = entry.Title, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 1, Parent = body }, "Text", "FontBold")
	if entry.Description ~= "" then
		UI.label(ctx, { Text = entry.Description, TextSize = 12, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 2, Parent = body }, "SubText")
	end

	local away = UDim2.fromOffset((position:sub(-5) == "Right" and 1 or -1) * (WIDTH + 24), 0)
	local list = self.active[position]
	local handle = { Instance = slot, Title = title.Text, Dismissed = false, Position = position }
	function handle.Dismiss()
		if handle.Dismissed then
			return
		end
		handle.Dismissed = true
		local i = table.find(list, handle)
		if i then
			table.remove(list, i)
		end
		anim:Play("Notification", card, { Position = away }, function()
			slot:Destroy()
		end)
	end

	local close = Creator.new("TextButton", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(28, 28), Parent = card })
	local Icons = require(script.Parent.Icons)
	local x = Icons.Create(ctx, "x", 10, "SubText", close)
	x.Position = UDim2.fromOffset(9, 9)
	close.Activated:Connect(handle.Dismiss)

	card.Position = anim:IsEnabled("Notification") and away or UDim2.new()
	anim:Play("Notification", card, { Position = UDim2.new() })

	table.insert(list, handle)
	while #list > MAX_VISIBLE do
		list[1].Dismiss()
	end
	if duration > 0 then
		local timer = Creator.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -3), Size = UDim2.new(1, -20, 0, 2), Parent = card })
		theme:Bind(timer, { BackgroundColor3 = accent })
		if anim.Enabled then
			game:GetService("TweenService"):Create(timer, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
		end
		task.delay(duration, handle.Dismiss)
	end
	return handle
end

function Center:Clear()
	for _, list in pairs(self.active) do
		for _, handle in ipairs(table.clone(list)) do
			handle.Dismiss()
		end
	end
	table.clear(self.History)
	self.Changed:Fire()
end

-- Called when the window is destroyed; pending timers become no-ops.
function Center:Destroy()
	for _, list in pairs(self.active) do
		for _, handle in ipairs(list) do
			handle.Dismissed = true
		end
		table.clear(list)
	end
	self.Changed:Destroy()
end

function Center:Count()
	local total = 0
	for _, list in pairs(self.active) do
		total = total + #list
	end
	return total
end

return Notifications
end)

-- >>> src/Core/RankSystem.lua
define("Core.RankSystem", function(script, require)
-- NexoR | Core/RankSystem | Origin: original NexoR module.
-- Ranks are cosmetic on the client. Always check permissions on the server.
local RankSystem = {}

RankSystem.Ranks = table.freeze({ "Owner", "Admin", "Tester", "VIP", "Premium", "Member", "No Member" })
local PRIORITY = { ["Owner"] = 7, ["Admin"] = 6, ["Tester"] = 5, ["VIP"] = 4, ["Premium"] = 3, ["Member"] = 2, ["No Member"] = 1 }
local STYLES = {
	["Owner"] = { Color = "FF6A00", Filled = true },
	["Admin"] = { Color = "E5484D", Filled = true },
	["Tester"] = { Color = "30A46C", Filled = false },
	["VIP"] = { Color = "F5C518", Filled = true },
	["Premium"] = { Color = "B18CFF", Filled = false },
	["Member"] = { Color = "4C9AFF", Filled = false },
	["No Member"] = { Color = "8A8A8A", Filled = false },
}

local verifier = nil

-- Hook for the future Discord verification. fn(player) -> true if verified.
-- A verifier can only grant "Member"; it can never grant or overwrite a higher rank.
function RankSystem.SetVerificationProvider(fn)
	assert(fn == nil or typeof(fn) == "function", "provider must be a function")
	verifier = fn
end

function RankSystem.IsValid(rank)
	return PRIORITY[rank] ~= nil
end

-- May yield if the verification provider yields.
function RankSystem.Resolve(player, config)
	local best = "No Member"
	local function consider(rank)
		if rank == nil then
			return
		end
		if not PRIORITY[rank] then
			warn("[NexoR] unknown rank in configuration: " .. tostring(rank))
		elseif PRIORITY[rank] > PRIORITY[best] then
			best = rank
		end
	end
	if not player then
		return best
	end
	if config then
		consider(config.ByUserId and config.ByUserId[player.UserId])
		consider(config.ByUsername and config.ByUsername[string.lower(player.Name)])
	end
	if verifier then
		local ok, verified = pcall(verifier, player)
		if ok and verified == true then
			consider("Member")
		elseif not ok then
			warn("[NexoR] verification provider failed: " .. tostring(verified))
		end
	end
	return best
end

function RankSystem.Style(rank)
	local style = STYLES[rank] or STYLES["No Member"]
	return { Color = Color3.fromHex(style.Color), Filled = style.Filled }
end

return RankSystem
end)

-- >>> src/Core/Signal.lua
define("Core.Signal", function(script, require)
-- NexoR | Core/Signal | Origin: original NexoR module.
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _nodes = {} }, Signal)
end

function Signal:Connect(fn)
	local nodes = self._nodes
	local node = { fn = fn }
	table.insert(nodes, node)
	return {
		Disconnect = function()
			local i = table.find(nodes, node)
			if i then
				table.remove(nodes, i)
			end
		end,
	}
end

function Signal:Fire(...)
	for _, node in ipairs(table.clone(self._nodes)) do
		local ok, err = pcall(node.fn, ...)
		if not ok then
			warn("[NexoR] event handler error: " .. tostring(err))
		end
	end
end

function Signal:Destroy()
	table.clear(self._nodes)
end

return Signal
end)

-- >>> src/Core/Themes.lua
define("Core.Themes", function(script, require)
-- NexoR | Core/Themes | Origin: theme-tag registry pattern adapted from WindUI (re-implemented); themes are NexoR's own.
local Signal = require(script.Parent.Signal)

local Themes = {}

local COLOR_KEYS = {
	"Primary", "Secondary", "Light", "Background", "Surface", "Panel", "Element",
	"Border", "Text", "SubText", "Success", "Error", "Warning", "Info",
}
local NUMBER_KEYS = {
	WindowTransparency = { 0, 0.9 },
	BackgroundTransparency = { 0, 0.9 },
	ElementTransparency = { 0, 0.9 },
	CornerRadius = { 0, 20 },
	Spacing = { 2, 16 },
}

Themes.Fonts = {
	["Builder Sans"] = { "BuilderSans", "BuilderSansMedium", "BuilderSansBold" },
	["Gotham"] = { "Gotham", "GothamMedium", "GothamBold" },
	["Source Sans"] = { "SourceSans", "SourceSansSemibold", "SourceSansBold" },
}
Themes.FontOrder = { "Builder Sans", "Gotham", "Source Sans" }

local function hex(value)
	return Color3.fromHex(value)
end

local BASE = {
	Primary = hex("FF6A00"), Secondary = hex("D94A00"), Light = hex("FF8C32"),
	Background = hex("080808"), Surface = hex("101010"), Panel = hex("151515"), Element = hex("1B1B1B"),
	Border = hex("292929"), Text = hex("FFFFFF"), SubText = hex("A0A0A0"),
	Success = hex("30A46C"), Error = hex("E5484D"), Warning = hex("F5C518"), Info = hex("4C9AFF"),
	WindowTransparency = 0, BackgroundTransparency = 0, ElementTransparency = 0,
	BordersVisible = true, CornerRadius = 8, Spacing = 8, FontFamily = "Builder Sans",
}

local function extend(changes)
	local theme = table.clone(BASE)
	for key, value in pairs(changes) do
		theme[key] = value
	end
	return theme
end

Themes.Presets = {
	["NexoR Orange"] = extend({}),
	["Dark Modern"] = extend({
		Primary = hex("5B8CFF"), Secondary = hex("3A66D6"), Light = hex("8FB0FF"),
		Background = hex("0F1115"), Surface = hex("14171D"), Panel = hex("1A1E26"), Element = hex("222732"),
		Border = hex("303744"), SubText = hex("9AA3B2"), CornerRadius = 10,
	}),
	["Midnight"] = extend({
		Primary = hex("8B7CFF"), Secondary = hex("5E4FD8"), Light = hex("ADA2FF"),
		Background = hex("060916"), Surface = hex("0B1024"), Panel = hex("10162E"), Element = hex("171F3D"),
		Border = hex("27315A"), SubText = hex("97A0C3"),
	}),
	["Liquid Glass"] = extend({
		Primary = hex("FF8C32"), Secondary = hex("FF6A00"), Light = hex("FFB578"),
		Background = hex("1C1D22"), Surface = hex("2A2C33"), Panel = hex("30323A"), Element = hex("3A3D46"),
		Border = hex("8E929E"), SubText = hex("C4C7CF"),
		WindowTransparency = 0.12, BackgroundTransparency = 0.35, ElementTransparency = 0.35, CornerRadius = 14,
	}),
	["Minimal"] = extend({
		Primary = hex("EDEDED"), Secondary = hex("BDBDBD"), Light = hex("FFFFFF"),
		Background = hex("0C0C0C"), Surface = hex("0C0C0C"), Panel = hex("101010"), Element = hex("141414"),
		Border = hex("232323"), SubText = hex("8F8F8F"), CornerRadius = 4, Spacing = 6,
	}),
}
Themes.Order = { "NexoR Orange", "Dark Modern", "Midnight", "Liquid Glass", "Minimal" }
local BUILT_IN = table.clone(Themes.Order)

local function validValue(key, value)
	if table.find(COLOR_KEYS, key) then
		return typeof(value) == "Color3"
	end
	local range = NUMBER_KEYS[key]
	if range then
		return typeof(value) == "number" and value >= range[1] and value <= range[2]
	end
	if key == "BordersVisible" then
		return typeof(value) == "boolean"
	end
	if key == "FontFamily" then
		return Themes.Fonts[value] ~= nil
	end
	return false
end

-- Library-wide registration for developer themes. Missing keys fall back to NexoR Orange.
function Themes.Register(name, definition)
	assert(typeof(name) == "string" and name ~= "", "theme name required")
	assert(not table.find(BUILT_IN, name), "built-in themes cannot be replaced")
	local theme = table.clone(BASE)
	for key, value in pairs(definition or {}) do
		if validValue(key, value) then
			theme[key] = value
		else
			warn("[NexoR] ignored invalid theme value: " .. tostring(key))
		end
	end
	if not Themes.Presets[name] then
		table.insert(Themes.Order, name)
	end
	Themes.Presets[name] = theme
end

-- WCAG relative luminance, used to pick readable text on accent fills.
function Themes.TextOn(color)
	local function channel(c)
		return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
	end
	local luminance = 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
	return luminance > 0.18 and Color3.new(0, 0, 0) or Color3.new(1, 1, 1)
end

local function font(name)
	local ok, item = pcall(function()
		return Enum.Font[name]
	end)
	return ok and item or Enum.Font.Gotham
end

local function serialize(values)
	local out = {}
	for key, value in pairs(values) do
		out[key] = typeof(value) == "Color3" and ("#" .. value:ToHex()) or value
	end
	return out
end

local function deserialize(data)
	local out = {}
	if typeof(data) ~= "table" then
		return out
	end
	for key, value in pairs(data) do
		if table.find(COLOR_KEYS, key) and typeof(value) == "string" then
			local ok, color = pcall(Color3.fromHex, value)
			value = ok and color or nil
		end
		if value ~= nil and validValue(key, value) then
			out[key] = value
		end
	end
	return out
end

local Manager = {}
Manager.__index = Manager

function Themes.new(name)
	local self = setmetatable({ Name = "NexoR Orange", Overrides = {}, Custom = {}, Current = {}, Changed = Signal.new(), _bindings = {} }, Manager)
	if Themes.Presets[name] then
		self.Name = name
	end
	self:_rebuild()
	return self
end

function Manager:Resolve(name)
	return self.Custom[name] or Themes.Presets[name]
end

function Manager:List()
	local names = table.clone(Themes.Order)
	local custom = {}
	for name in pairs(self.Custom) do
		table.insert(custom, name)
	end
	table.sort(custom)
	for _, name in ipairs(custom) do
		table.insert(names, name)
	end
	return names
end

function Manager:_rebuild()
	local current = table.clone(self:Resolve(self.Name) or BASE)
	for key, value in pairs(self.Overrides) do
		current[key] = value
	end
	local set = Themes.Fonts[current.FontFamily] or Themes.Fonts["Builder Sans"]
	current.Font, current.FontMedium, current.FontBold = font(set[1]), font(set[2]), font(set[3])
	current.OnPrimary = Themes.TextOn(current.Primary)
	current.ElementHover = current.Element:Lerp(current.Text, 0.06)
	current.BorderTransparency = current.BordersVisible and 0 or 1
	self.Current = current
end

local function apply(instance, map, current)
	for property, key in pairs(map) do
		local value
		if typeof(key) == "function" then
			value = key(current)
		else
			value = current[key]
		end
		if value ~= nil then
			instance[property] = value
		end
	end
end

-- Bind instance properties to theme keys (string) or functions of the theme table.
function Manager:Bind(instance, map)
	local existing = self._bindings[instance]
	if existing then
		for property, key in pairs(map) do
			existing[property] = key
		end
	else
		self._bindings[instance] = table.clone(map)
		instance.Destroying:Connect(function()
			self._bindings[instance] = nil
		end)
	end
	apply(instance, map, self.Current)
	return instance
end

function Manager:Refresh(instance)
	local map = self._bindings[instance]
	if map then
		apply(instance, map, self.Current)
	end
end

function Manager:Update()
	self:_rebuild()
	for instance, map in pairs(self._bindings) do
		apply(instance, map, self.Current)
	end
	self.Changed:Fire(self.Current)
end

function Manager:SetTheme(name)
	if not self:Resolve(name) then
		return false
	end
	self.Name = name
	self.Overrides = {}
	self:Update()
	return true
end

function Manager:Override(key, value)
	if not validValue(key, value) then
		warn("[NexoR] invalid theme override: " .. tostring(key))
		return false
	end
	self.Overrides[key] = value
	self:Update()
	return true
end

function Manager:ClearOverrides()
	self.Overrides = {}
	self:Update()
end

local function values(theme)
	local out = {}
	for key in pairs(BASE) do
		out[key] = theme[key]
	end
	return out
end

function Manager:SaveCustom(name)
	if typeof(name) ~= "string" then
		return false
	end
	name = name:match("^%s*(.-)%s*$")
	if name == "" or #name > 40 or Themes.Presets[name] then
		return false
	end
	self.Custom[name] = values(self.Current)
	self.Name = name
	self.Overrides = {}
	self:Update()
	return true
end

function Manager:DeleteCustom(name)
	if not self.Custom[name] then
		return false
	end
	self.Custom[name] = nil
	if self.Name == name then
		self:SetTheme("NexoR Orange")
	end
	return true
end

function Manager:Export()
	local custom = {}
	for name, theme in pairs(self.Custom) do
		custom[name] = serialize(theme)
	end
	return { name = self.Name, overrides = serialize(self.Overrides), custom = custom }
end

-- Adds saved custom themes without changing the current selection.
function Manager:ImportCustom(custom)
	if typeof(custom) ~= "table" then
		return
	end
	for name, stored in pairs(custom) do
		if typeof(name) == "string" and not Themes.Presets[name] then
			local theme = table.clone(BASE)
			for key, value in pairs(deserialize(stored)) do
				theme[key] = value
			end
			self.Custom[name] = theme
		end
	end
	self:Update()
end

function Manager:Import(data)
	if typeof(data) ~= "table" then
		return
	end
	self:ImportCustom(data.custom)
	if typeof(data.name) == "string" and self:Resolve(data.name) then
		self.Name = data.name
	end
	self.Overrides = deserialize(data.overrides)
	self:Update()
end

return Themes
end)

-- >>> src/Core/UI.lua
define("Core.UI", function(script, require)
-- NexoR | Core/UI | Origin: original NexoR module. Small themed building blocks.
local Creator = require(script.Parent.Creator)

local UI = {}

function UI.label(ctx, props, color, font)
	local label = Creator.new("TextLabel", props)
	ctx.theme:Bind(label, { TextColor3 = color or "Text", Font = font or "Font" })
	return label
end

function UI.corner(ctx, parent, radius)
	local corner = Creator.new("UICorner", { Parent = parent })
	if radius then
		corner.CornerRadius = radius
	else
		ctx.theme:Bind(corner, { CornerRadius = function(t)
			return UDim.new(0, t.CornerRadius)
		end })
	end
	return corner
end

function UI.stroke(ctx, parent, color)
	local stroke = Creator.new("UIStroke", { Parent = parent })
	ctx.theme:Bind(stroke, { Color = color or "Border", Transparency = "BorderTransparency" })
	return stroke
end

function UI.padding(parent, top, right, bottom, left)
	right = right or top
	bottom = bottom or top
	left = left or right
	return Creator.new("UIPadding", {
		PaddingTop = UDim.new(0, top), PaddingRight = UDim.new(0, right),
		PaddingBottom = UDim.new(0, bottom), PaddingLeft = UDim.new(0, left),
		Parent = parent,
	})
end

-- spacing: number, or nil to follow the theme's element spacing.
function UI.list(parent, spacing, direction, ctx)
	local layout = Creator.new("UIListLayout", { FillDirection = direction or Enum.FillDirection.Vertical, Parent = parent })
	if spacing then
		layout.Padding = UDim.new(0, spacing)
	else
		ctx.theme:Bind(layout, { Padding = function(t)
			return UDim.new(0, t.Spacing)
		end })
	end
	return layout
end

-- style: "primary" | "secondary" | "danger"
function UI.button(ctx, props, style)
	local button = Creator.new("TextButton", props)
	UI.corner(ctx, button)
	local fill = function(t)
		if style == "primary" then
			return t.Primary
		elseif style == "danger" then
			return t.Error
		end
		return t.ElementHover
	end
	ctx.theme:Bind(button, {
		BackgroundColor3 = fill,
		TextColor3 = function(t)
			if style == "primary" then
				return t.OnPrimary
			elseif style == "danger" then
				return Color3.new(1, 1, 1)
			end
			return t.Text
		end,
		Font = "FontMedium",
	})
	if style ~= "primary" and style ~= "danger" then
		UI.stroke(ctx, button)
	end
	if style == "primary" then
		button.MouseEnter:Connect(function()
			ctx.anim:Play("ButtonHover", button, { BackgroundColor3 = ctx.theme.Current.Secondary })
		end)
		button.MouseLeave:Connect(function()
			ctx.anim:Play("ButtonHover", button, { BackgroundColor3 = ctx.theme.Current.Primary })
		end)
	end
	UI.hover(ctx, button)
	return button
end

-- Hover and press feedback using a UIScale so layout is not disturbed.
-- factor < 1 keeps the motion subtle on wide rows.
function UI.hover(ctx, button, factor)
	local scale = Creator.new("UIScale", { Parent = button })
	local anim = ctx.anim
	factor = factor or 1
	button.MouseEnter:Connect(function()
		anim:Play("ButtonHover", scale, { Scale = 1 + factor * anim:Offset(0.015, "ButtonHover") })
	end)
	button.MouseLeave:Connect(function()
		anim:Play("ButtonHover", scale, { Scale = 1 })
	end)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			anim:Play("ButtonClick", scale, { Scale = 1 - factor * anim:Offset(0.03, "ButtonClick") })
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			anim:Play("ButtonClick", scale, { Scale = 1 })
		end
	end)
	return scale
end

-- Runs developer callbacks without letting their errors break the interface.
function UI.safe(fn, ...)
	if typeof(fn) ~= "function" then
		return
	end
	task.spawn(function(...)
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[NexoR] callback error: " .. tostring(err))
		end
	end, ...)
end

return UI
end)

-- >>> src/Core/Window.lua
define("Core.Window", function(script, require)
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
end)

-- >>> src/Locales/de.lua
define("Locales.de", function(script, require)
-- NexoR locale: de. Generated by tools/build_locales.py.
return {
	["common.ok"] = "OK",
	["common.cancel"] = "Abbrechen",
	["common.confirm"] = "Bestätigen",
	["common.close"] = "Schließen",
	["common.reset"] = "Zurücksetzen",
	["common.save"] = "Speichern",
	["common.load"] = "Laden",
	["common.delete"] = "Löschen",
	["common.rename"] = "Umbenennen",
	["common.send"] = "Senden",
	["common.preview"] = "Vorschau",
	["common.search"] = "Suchen",
	["common.auto"] = "Automatisch",
	["common.on"] = "Ein",
	["common.off"] = "Aus",
	["common.yes"] = "Ja",
	["common.no"] = "Nein",
	["common.unavailable"] = "Nicht verfügbar",
	["common.loading"] = "Wird geladen…",
	["tab.dashboard"] = "Übersicht",
	["tab.components"] = "UI-Komponenten",
	["tab.appearance"] = "Darstellung",
	["tab.themes"] = "Theme-Studio",
	["tab.animations"] = "Animationsstudio",
	["tab.mobile"] = "Mobiles HUD",
	["tab.configs"] = "Konfigurationen",
	["tab.notifications"] = "Mitteilungen",
	["tab.settings"] = "Einstellungen",
	["tab.about"] = "Über NexoR",
	["dash.profile"] = "Profil",
	["dash.account"] = "Kontoinformationen",
	["dash.userid"] = "Benutzer-ID",
	["dash.country"] = "Land oder Region",
	["dash.language"] = "Sprache",
	["dash.rank"] = "Rang",
	["dash.age"] = "Kontoalter",
	["dash.days"] = "%s Tage",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "Verifiziert-Abzeichen",
	["dash.input"] = "Eingabe",
	["dash.touch"] = "Touch",
	["dash.keyboard"] = "Tastatur und Maus",
	["comp.interactive"] = "Interaktive Komponenten",
	["comp.info"] = "Informationskomponenten",
	["comp.advanced"] = "Erweiterte Komponenten",
	["app.scale"] = "Oberflächengröße",
	["app.windowAlpha"] = "Fenstertransparenz",
	["app.bgAlpha"] = "Hintergrundtransparenz",
	["app.borders"] = "Rahmen anzeigen",
	["app.borderColor"] = "Rahmenfarbe",
	["app.radius"] = "Eckenradius",
	["app.spacing"] = "Elementabstand",
	["app.font"] = "Schriftart",
	["app.accent"] = "Akzentfarbe",
	["app.blur"] = "Hintergrundunschärfe",
	["app.blurHint"] = "Macht die ganze Spielansicht unscharf, solange das Fenster offen ist.",
	["theme.theme"] = "Design",
	["theme.primary"] = "Primärfarbe",
	["theme.secondary"] = "Sekundärfarbe",
	["theme.background"] = "Hintergrund",
	["theme.surface"] = "Zweiter Hintergrund",
	["theme.panel"] = "Panel-Hintergrund",
	["theme.element"] = "Element-Hintergrund",
	["theme.name"] = "Name des Designs",
	["theme.save"] = "Design speichern",
	["theme.delete"] = "Eigenes Design löschen",
	["theme.reset"] = "Design zurücksetzen",
	["theme.saved"] = "Design gespeichert",
	["theme.deleted"] = "Design gelöscht",
	["theme.invalid"] = "Neuen Design-Namen eingeben",
	["theme.preview"] = "Live-Vorschau",
	["theme.previewText"] = "Änderungen gelten sofort für alle Komponenten.",
	["anim.enable"] = "Animationen",
	["anim.intensity"] = "Intensität",
	["anim.type"] = "Animation",
	["anim.duration"] = "Dauer",
	["anim.style"] = "Easing-Stil",
	["anim.direction"] = "Easing-Richtung",
	["anim.typeEnabled"] = "Diese Animation aktivieren",
	["anim.reset"] = "Animationen zurücksetzen",
	["mobile.mode"] = "Mobilmodus",
	["mobile.compact"] = "Kompaktmodus",
	["mobile.floating"] = "Schwebende Taste",
	["mobile.size"] = "Tastengröße",
	["mobile.resetPos"] = "Tastenposition zurücksetzen",
	["mobile.hide"] = "Fenster ausblenden",
	["mobile.hint"] = "Zieh die Taste beliebig. Tippe darauf, um das Fenster ein- oder auszublenden.",
	["config.storage"] = "Speicher",
	["config.persistent"] = "In deinem Konto gespeichert",
	["config.session"] = "Nur diese Sitzung. Füge das Server-Skript hinzu, um Profile zu behalten.",
	["config.profile"] = "Profil",
	["config.name"] = "Profilname",
	["config.setDefault"] = "Als Standard festlegen",
	["config.autoLoad"] = "Standardprofil beim Start laden",
	["config.default"] = "Standard: %s",
	["config.saved"] = "Profil gespeichert",
	["config.loaded"] = "Profil geladen",
	["config.deleted"] = "Profil gelöscht",
	["config.renamed"] = "Profil umbenannt",
	["config.resetDone"] = "Oberfläche zurückgesetzt",
	["config.defaultSet"] = "Standardprofil festgelegt",
	["config.error"] = "Konfigurationsfehler",
	["config.deleteAsk"] = "Profil „%s“ löschen?",
	["notif.type"] = "Typ",
	["notif.title"] = "Titel",
	["notif.description"] = "Beschreibung",
	["notif.duration"] = "Dauer",
	["notif.position"] = "Position",
	["notif.color"] = "Eigene Farbe",
	["notif.history"] = "Verlauf",
	["notif.clear"] = "Alle löschen",
	["notif.empty"] = "Noch keine Mitteilungen",
	["notif.test"] = "Testmitteilung",
	["notif.testBody"] = "So sehen deine Mitteilungen aus.",
	["pos.TopRight"] = "Oben rechts",
	["pos.TopLeft"] = "Oben links",
	["pos.BottomRight"] = "Unten rechts",
	["pos.BottomLeft"] = "Unten links",
	["type.Success"] = "Erfolg",
	["type.Error"] = "Fehler",
	["type.Warning"] = "Warnung",
	["type.Info"] = "Information",
	["type.Custom"] = "Benutzerdefiniert",
	["set.general"] = "Allgemein",
	["set.defaultTheme"] = "Standarddesign",
	["set.language"] = "Sprache",
	["set.toggleKey"] = "Taste zum Ein-/Ausblenden",
	["set.reopen"] = "Schließen und neu öffnen",
	["set.reset"] = "Oberfläche zurücksetzen",
	["set.resetAsk"] = "Alle Einstellungen zurücksetzen?",
	["set.notifications"] = "Mitteilungen",
	["set.notifEnabled"] = "Mitteilungen anzeigen",
	["set.configs"] = "Konfiguration",
	["set.openConfigs"] = "Konfigurationen öffnen",
	["about.version"] = "Version",
	["about.developer"] = "Entwickler",
	["about.owner"] = "Eigentümer",
	["about.description"] = "Schwarz-orange UI-Bibliothek für Roblox mit Designs, Animationen, zehn Sprachen und Profilen.",
	["about.credits"] = "Mitwirkende",
	["about.license"] = "Lizenz",
	["about.docs"] = "Dokumentation",
	["about.docsText"] = "Im Ordner docs des Pakets. Noch keine Online-Dokumentation.",
	["window.reopenHint"] = "Drücke %s oder tippe auf die schwebende Taste.",
	["window.noResults"] = "Keine passenden Komponenten",
	["comp.callback"] = "Callback empfangen: %s",
}
end)

-- >>> src/Locales/en.lua
define("Locales.en", function(script, require)
-- NexoR locale: en. Generated by tools/build_locales.py.
return {
	["common.ok"] = "OK",
	["common.cancel"] = "Cancel",
	["common.confirm"] = "Confirm",
	["common.close"] = "Close",
	["common.reset"] = "Reset",
	["common.save"] = "Save",
	["common.load"] = "Load",
	["common.delete"] = "Delete",
	["common.rename"] = "Rename",
	["common.send"] = "Send",
	["common.preview"] = "Preview",
	["common.search"] = "Search",
	["common.auto"] = "Automatic",
	["common.on"] = "On",
	["common.off"] = "Off",
	["common.yes"] = "Yes",
	["common.no"] = "No",
	["common.unavailable"] = "Unavailable",
	["common.loading"] = "Loading…",
	["tab.dashboard"] = "Dashboard",
	["tab.components"] = "UI Components",
	["tab.appearance"] = "Appearance",
	["tab.themes"] = "Theme Studio",
	["tab.animations"] = "Animation Studio",
	["tab.mobile"] = "Mobile HUD",
	["tab.configs"] = "Configuration Manager",
	["tab.notifications"] = "Notification Center",
	["tab.settings"] = "Settings",
	["tab.about"] = "About NexoR",
	["dash.profile"] = "Profile",
	["dash.account"] = "Account information",
	["dash.userid"] = "User ID",
	["dash.country"] = "Country or region",
	["dash.language"] = "Language",
	["dash.rank"] = "Rank",
	["dash.age"] = "Account age",
	["dash.days"] = "%s days",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "Verified badge",
	["dash.input"] = "Input",
	["dash.touch"] = "Touch",
	["dash.keyboard"] = "Keyboard and mouse",
	["comp.interactive"] = "Interactive components",
	["comp.info"] = "Informational components",
	["comp.advanced"] = "Advanced components",
	["app.scale"] = "UI scale",
	["app.windowAlpha"] = "Window transparency",
	["app.bgAlpha"] = "Background transparency",
	["app.borders"] = "Show borders",
	["app.borderColor"] = "Border color",
	["app.radius"] = "Corner radius",
	["app.spacing"] = "Element spacing",
	["app.font"] = "Font",
	["app.accent"] = "Accent color",
	["app.blur"] = "Background blur",
	["app.blurHint"] = "Blurs the whole game view while the window is open.",
	["theme.theme"] = "Theme",
	["theme.primary"] = "Primary color",
	["theme.secondary"] = "Secondary color",
	["theme.background"] = "Background",
	["theme.surface"] = "Secondary background",
	["theme.panel"] = "Panel background",
	["theme.element"] = "Element background",
	["theme.name"] = "Custom theme name",
	["theme.save"] = "Save theme",
	["theme.delete"] = "Delete custom theme",
	["theme.reset"] = "Reset theme",
	["theme.saved"] = "Theme saved",
	["theme.deleted"] = "Theme deleted",
	["theme.invalid"] = "Enter a new theme name",
	["theme.preview"] = "Live preview",
	["theme.previewText"] = "Changes apply to every component right away.",
	["anim.enable"] = "Animations",
	["anim.intensity"] = "Intensity",
	["anim.type"] = "Animation",
	["anim.duration"] = "Duration",
	["anim.style"] = "Easing style",
	["anim.direction"] = "Easing direction",
	["anim.typeEnabled"] = "Enable this animation",
	["anim.reset"] = "Reset animations",
	["mobile.mode"] = "Mobile mode",
	["mobile.compact"] = "Compact mode",
	["mobile.floating"] = "Floating button",
	["mobile.size"] = "Button size",
	["mobile.resetPos"] = "Reset button position",
	["mobile.hide"] = "Hide window",
	["mobile.hint"] = "Drag the floating button anywhere. Tap it to show or hide the window.",
	["config.storage"] = "Storage",
	["config.persistent"] = "Saved to your account",
	["config.session"] = "This session only. Add the storage server script to keep profiles.",
	["config.profile"] = "Profile",
	["config.name"] = "Profile name",
	["config.setDefault"] = "Set as default",
	["config.autoLoad"] = "Load default profile on start",
	["config.default"] = "Default: %s",
	["config.saved"] = "Profile saved",
	["config.loaded"] = "Profile loaded",
	["config.deleted"] = "Profile deleted",
	["config.renamed"] = "Profile renamed",
	["config.resetDone"] = "Interface reset",
	["config.defaultSet"] = "Default profile set",
	["config.error"] = "Configuration error",
	["config.deleteAsk"] = "Delete profile “%s”?",
	["notif.type"] = "Type",
	["notif.title"] = "Title",
	["notif.description"] = "Description",
	["notif.duration"] = "Duration",
	["notif.position"] = "Position",
	["notif.color"] = "Custom color",
	["notif.history"] = "History",
	["notif.clear"] = "Clear all",
	["notif.empty"] = "No notifications yet",
	["notif.test"] = "Test notification",
	["notif.testBody"] = "This is how your notifications will look.",
	["pos.TopRight"] = "Top right",
	["pos.TopLeft"] = "Top left",
	["pos.BottomRight"] = "Bottom right",
	["pos.BottomLeft"] = "Bottom left",
	["type.Success"] = "Success",
	["type.Error"] = "Error",
	["type.Warning"] = "Warning",
	["type.Info"] = "Information",
	["type.Custom"] = "Custom",
	["set.general"] = "General",
	["set.defaultTheme"] = "Default theme",
	["set.language"] = "Language",
	["set.toggleKey"] = "Show or hide key",
	["set.reopen"] = "Close and reopen",
	["set.reset"] = "Reset interface",
	["set.resetAsk"] = "Reset every setting to its default?",
	["set.notifications"] = "Notifications",
	["set.notifEnabled"] = "Show notifications",
	["set.configs"] = "Configuration",
	["set.openConfigs"] = "Open Configuration Manager",
	["about.version"] = "Version",
	["about.developer"] = "Developer",
	["about.owner"] = "Owner",
	["about.description"] = "A black and orange Roblox UI library with themes, animations, ten languages and configuration profiles.",
	["about.credits"] = "Credits",
	["about.license"] = "License",
	["about.docs"] = "Documentation",
	["about.docsText"] = "Included in the docs folder of the package. No online documentation yet.",
	["window.reopenHint"] = "Press %s or tap the floating button to reopen.",
	["window.noResults"] = "No matching components",
	["comp.callback"] = "Callback received: %s",
}
end)

-- >>> src/Locales/es.lua
define("Locales.es", function(script, require)
-- NexoR locale: es. Generated by tools/build_locales.py.
return {
	["common.ok"] = "Aceptar",
	["common.cancel"] = "Cancelar",
	["common.confirm"] = "Confirmar",
	["common.close"] = "Cerrar",
	["common.reset"] = "Restablecer",
	["common.save"] = "Guardar",
	["common.load"] = "Cargar",
	["common.delete"] = "Eliminar",
	["common.rename"] = "Renombrar",
	["common.send"] = "Enviar",
	["common.preview"] = "Vista previa",
	["common.search"] = "Buscar",
	["common.auto"] = "Automático",
	["common.on"] = "Activado",
	["common.off"] = "Desactivado",
	["common.yes"] = "Sí",
	["common.no"] = "No",
	["common.unavailable"] = "No disponible",
	["common.loading"] = "Cargando…",
	["tab.dashboard"] = "Panel",
	["tab.components"] = "Componentes UI",
	["tab.appearance"] = "Apariencia",
	["tab.themes"] = "Estudio de temas",
	["tab.animations"] = "Estudio de animación",
	["tab.mobile"] = "HUD móvil",
	["tab.configs"] = "Configuraciones",
	["tab.notifications"] = "Notificaciones",
	["tab.settings"] = "Ajustes",
	["tab.about"] = "Acerca de NexoR",
	["dash.profile"] = "Perfil",
	["dash.account"] = "Información de la cuenta",
	["dash.userid"] = "ID de usuario",
	["dash.country"] = "País o región",
	["dash.language"] = "Idioma",
	["dash.rank"] = "Rango",
	["dash.age"] = "Antigüedad de la cuenta",
	["dash.days"] = "%s días",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "Insignia verificada",
	["dash.input"] = "Controles",
	["dash.touch"] = "Táctil",
	["dash.keyboard"] = "Teclado y ratón",
	["comp.interactive"] = "Componentes interactivos",
	["comp.info"] = "Componentes informativos",
	["comp.advanced"] = "Componentes avanzados",
	["app.scale"] = "Escala de la interfaz",
	["app.windowAlpha"] = "Transparencia de ventana",
	["app.bgAlpha"] = "Transparencia del fondo",
	["app.borders"] = "Mostrar bordes",
	["app.borderColor"] = "Color de borde",
	["app.radius"] = "Radio de esquinas",
	["app.spacing"] = "Espaciado",
	["app.font"] = "Fuente",
	["app.accent"] = "Color de acento",
	["app.blur"] = "Desenfoque de fondo",
	["app.blurHint"] = "Desenfoca toda la vista del juego mientras la ventana está abierta.",
	["theme.theme"] = "Tema",
	["theme.primary"] = "Color principal",
	["theme.secondary"] = "Color secundario",
	["theme.background"] = "Fondo",
	["theme.surface"] = "Fondo secundario",
	["theme.panel"] = "Fondo de paneles",
	["theme.element"] = "Fondo de elementos",
	["theme.name"] = "Nombre del tema",
	["theme.save"] = "Guardar tema",
	["theme.delete"] = "Eliminar tema propio",
	["theme.reset"] = "Restablecer tema",
	["theme.saved"] = "Tema guardado",
	["theme.deleted"] = "Tema eliminado",
	["theme.invalid"] = "Escribe un nombre de tema nuevo",
	["theme.preview"] = "Vista previa en vivo",
	["theme.previewText"] = "Los cambios se aplican al instante a todos los componentes.",
	["anim.enable"] = "Animaciones",
	["anim.intensity"] = "Intensidad",
	["anim.type"] = "Animación",
	["anim.duration"] = "Duración",
	["anim.style"] = "Estilo de transición",
	["anim.direction"] = "Dirección de transición",
	["anim.typeEnabled"] = "Activar esta animación",
	["anim.reset"] = "Restablecer animaciones",
	["mobile.mode"] = "Modo móvil",
	["mobile.compact"] = "Modo compacto",
	["mobile.floating"] = "Botón flotante",
	["mobile.size"] = "Tamaño del botón",
	["mobile.resetPos"] = "Restablecer posición del botón",
	["mobile.hide"] = "Ocultar ventana",
	["mobile.hint"] = "Arrastra el botón flotante donde quieras. Tócalo para mostrar u ocultar la ventana.",
	["config.storage"] = "Almacenamiento",
	["config.persistent"] = "Se guarda en tu cuenta",
	["config.session"] = "Solo en esta sesión. Añade el script de servidor para conservar los perfiles.",
	["config.profile"] = "Perfil",
	["config.name"] = "Nombre del perfil",
	["config.setDefault"] = "Usar por defecto",
	["config.autoLoad"] = "Cargar el perfil por defecto al iniciar",
	["config.default"] = "Por defecto: %s",
	["config.saved"] = "Perfil guardado",
	["config.loaded"] = "Perfil cargado",
	["config.deleted"] = "Perfil eliminado",
	["config.renamed"] = "Perfil renombrado",
	["config.resetDone"] = "Interfaz restablecida",
	["config.defaultSet"] = "Perfil por defecto definido",
	["config.error"] = "Error de configuración",
	["config.deleteAsk"] = "¿Eliminar el perfil «%s»?",
	["notif.type"] = "Tipo",
	["notif.title"] = "Título",
	["notif.description"] = "Descripción",
	["notif.duration"] = "Duración",
	["notif.position"] = "Posición",
	["notif.color"] = "Color personalizado",
	["notif.history"] = "Historial",
	["notif.clear"] = "Borrar todo",
	["notif.empty"] = "Aún no hay notificaciones",
	["notif.test"] = "Notificación de prueba",
	["notif.testBody"] = "Así se verán tus notificaciones.",
	["pos.TopRight"] = "Arriba derecha",
	["pos.TopLeft"] = "Arriba izquierda",
	["pos.BottomRight"] = "Abajo derecha",
	["pos.BottomLeft"] = "Abajo izquierda",
	["type.Success"] = "Éxito",
	["type.Error"] = "Error",
	["type.Warning"] = "Advertencia",
	["type.Info"] = "Información",
	["type.Custom"] = "Personalizada",
	["set.general"] = "General",
	["set.defaultTheme"] = "Tema por defecto",
	["set.language"] = "Idioma",
	["set.toggleKey"] = "Tecla para mostrar u ocultar",
	["set.reopen"] = "Cerrar y volver a abrir",
	["set.reset"] = "Restablecer interfaz",
	["set.resetAsk"] = "¿Restablecer todos los ajustes?",
	["set.notifications"] = "Notificaciones",
	["set.notifEnabled"] = "Mostrar notificaciones",
	["set.configs"] = "Configuración",
	["set.openConfigs"] = "Abrir configuraciones",
	["about.version"] = "Versión",
	["about.developer"] = "Desarrollador",
	["about.owner"] = "Propietario",
	["about.description"] = "Biblioteca de interfaz para Roblox en negro y naranja, con temas, animaciones, diez idiomas y perfiles.",
	["about.credits"] = "Créditos",
	["about.license"] = "Licencia",
	["about.docs"] = "Documentación",
	["about.docsText"] = "Incluida en la carpeta docs del paquete. Aún no hay documentación en línea.",
	["window.reopenHint"] = "Pulsa %s o toca el botón flotante para volver a abrir.",
	["window.noResults"] = "Ningún componente coincide",
	["comp.callback"] = "Callback recibido: %s",
}
end)

-- >>> src/Locales/fr.lua
define("Locales.fr", function(script, require)
-- NexoR locale: fr. Generated by tools/build_locales.py.
return {
	["common.ok"] = "OK",
	["common.cancel"] = "Annuler",
	["common.confirm"] = "Confirmer",
	["common.close"] = "Fermer",
	["common.reset"] = "Réinitialiser",
	["common.save"] = "Enregistrer",
	["common.load"] = "Charger",
	["common.delete"] = "Supprimer",
	["common.rename"] = "Renommer",
	["common.send"] = "Envoyer",
	["common.preview"] = "Aperçu",
	["common.search"] = "Rechercher",
	["common.auto"] = "Automatique",
	["common.on"] = "Activé",
	["common.off"] = "Désactivé",
	["common.yes"] = "Oui",
	["common.no"] = "Non",
	["common.unavailable"] = "Indisponible",
	["common.loading"] = "Chargement…",
	["tab.dashboard"] = "Tableau de bord",
	["tab.components"] = "Composants UI",
	["tab.appearance"] = "Apparence",
	["tab.themes"] = "Studio de thèmes",
	["tab.animations"] = "Studio d’animation",
	["tab.mobile"] = "HUD mobile",
	["tab.configs"] = "Configurations",
	["tab.notifications"] = "Notifications",
	["tab.settings"] = "Paramètres",
	["tab.about"] = "À propos de NexoR",
	["dash.profile"] = "Profil",
	["dash.account"] = "Informations du compte",
	["dash.userid"] = "ID utilisateur",
	["dash.country"] = "Pays ou région",
	["dash.language"] = "Langue",
	["dash.rank"] = "Rang",
	["dash.age"] = "Ancienneté du compte",
	["dash.days"] = "%s jours",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "Badge vérifié",
	["dash.input"] = "Commandes",
	["dash.touch"] = "Tactile",
	["dash.keyboard"] = "Clavier et souris",
	["comp.interactive"] = "Composants interactifs",
	["comp.info"] = "Composants d’information",
	["comp.advanced"] = "Composants avancés",
	["app.scale"] = "Échelle de l’interface",
	["app.windowAlpha"] = "Transparence de la fenêtre",
	["app.bgAlpha"] = "Transparence du fond",
	["app.borders"] = "Afficher les bordures",
	["app.borderColor"] = "Couleur des bordures",
	["app.radius"] = "Arrondi des coins",
	["app.spacing"] = "Espacement",
	["app.font"] = "Police",
	["app.accent"] = "Couleur d’accent",
	["app.blur"] = "Flou d’arrière-plan",
	["app.blurHint"] = "Floute toute la vue du jeu quand la fenêtre est ouverte.",
	["theme.theme"] = "Thème",
	["theme.primary"] = "Couleur principale",
	["theme.secondary"] = "Couleur secondaire",
	["theme.background"] = "Arrière-plan",
	["theme.surface"] = "Fond secondaire",
	["theme.panel"] = "Fond des panneaux",
	["theme.element"] = "Fond des éléments",
	["theme.name"] = "Nom du thème",
	["theme.save"] = "Enregistrer le thème",
	["theme.delete"] = "Supprimer le thème perso",
	["theme.reset"] = "Réinitialiser le thème",
	["theme.saved"] = "Thème enregistré",
	["theme.deleted"] = "Thème supprimé",
	["theme.invalid"] = "Saisissez un nouveau nom",
	["theme.preview"] = "Aperçu en direct",
	["theme.previewText"] = "Les changements s’appliquent aussitôt à tous les composants.",
	["anim.enable"] = "Animations",
	["anim.intensity"] = "Intensité",
	["anim.type"] = "Animation",
	["anim.duration"] = "Durée",
	["anim.style"] = "Style d’interpolation",
	["anim.direction"] = "Sens d’interpolation",
	["anim.typeEnabled"] = "Activer cette animation",
	["anim.reset"] = "Réinitialiser les animations",
	["mobile.mode"] = "Mode mobile",
	["mobile.compact"] = "Mode compact",
	["mobile.floating"] = "Bouton flottant",
	["mobile.size"] = "Taille du bouton",
	["mobile.resetPos"] = "Replacer le bouton",
	["mobile.hide"] = "Masquer la fenêtre",
	["mobile.hint"] = "Faites glisser le bouton flottant. Touchez-le pour afficher ou masquer la fenêtre.",
	["config.storage"] = "Stockage",
	["config.persistent"] = "Enregistré sur votre compte",
	["config.session"] = "Session en cours uniquement. Ajoutez le script serveur pour conserver les profils.",
	["config.profile"] = "Profil",
	["config.name"] = "Nom du profil",
	["config.setDefault"] = "Définir par défaut",
	["config.autoLoad"] = "Charger le profil par défaut au démarrage",
	["config.default"] = "Par défaut : %s",
	["config.saved"] = "Profil enregistré",
	["config.loaded"] = "Profil chargé",
	["config.deleted"] = "Profil supprimé",
	["config.renamed"] = "Profil renommé",
	["config.resetDone"] = "Interface réinitialisée",
	["config.defaultSet"] = "Profil par défaut défini",
	["config.error"] = "Erreur de configuration",
	["config.deleteAsk"] = "Supprimer le profil « %s » ?",
	["notif.type"] = "Type",
	["notif.title"] = "Titre",
	["notif.description"] = "Description",
	["notif.duration"] = "Durée",
	["notif.position"] = "Position",
	["notif.color"] = "Couleur personnalisée",
	["notif.history"] = "Historique",
	["notif.clear"] = "Tout effacer",
	["notif.empty"] = "Aucune notification pour l’instant",
	["notif.test"] = "Notification de test",
	["notif.testBody"] = "Voici à quoi ressembleront vos notifications.",
	["pos.TopRight"] = "En haut à droite",
	["pos.TopLeft"] = "En haut à gauche",
	["pos.BottomRight"] = "En bas à droite",
	["pos.BottomLeft"] = "En bas à gauche",
	["type.Success"] = "Succès",
	["type.Error"] = "Erreur",
	["type.Warning"] = "Avertissement",
	["type.Info"] = "Information",
	["type.Custom"] = "Personnalisée",
	["set.general"] = "Général",
	["set.defaultTheme"] = "Thème par défaut",
	["set.language"] = "Langue",
	["set.toggleKey"] = "Touche afficher/masquer",
	["set.reopen"] = "Fermer et rouvrir",
	["set.reset"] = "Réinitialiser l’interface",
	["set.resetAsk"] = "Réinitialiser tous les paramètres ?",
	["set.notifications"] = "Notifications",
	["set.notifEnabled"] = "Afficher les notifications",
	["set.configs"] = "Configuration",
	["set.openConfigs"] = "Ouvrir les configurations",
	["about.version"] = "Version",
	["about.developer"] = "Développeur",
	["about.owner"] = "Propriétaire",
	["about.description"] = "Bibliothèque d’interface Roblox noir et orange : thèmes, animations, dix langues et profils.",
	["about.credits"] = "Crédits",
	["about.license"] = "Licence",
	["about.docs"] = "Documentation",
	["about.docsText"] = "Dans le dossier docs du paquet. Pas encore de documentation en ligne.",
	["window.reopenHint"] = "Appuyez sur %s ou touchez le bouton flottant pour rouvrir.",
	["window.noResults"] = "Aucun composant trouvé",
	["comp.callback"] = "Callback reçu : %s",
}
end)

-- >>> src/Locales/it.lua
define("Locales.it", function(script, require)
-- NexoR locale: it. Generated by tools/build_locales.py.
return {
	["common.ok"] = "OK",
	["common.cancel"] = "Annulla",
	["common.confirm"] = "Conferma",
	["common.close"] = "Chiudi",
	["common.reset"] = "Ripristina",
	["common.save"] = "Salva",
	["common.load"] = "Carica",
	["common.delete"] = "Elimina",
	["common.rename"] = "Rinomina",
	["common.send"] = "Invia",
	["common.preview"] = "Anteprima",
	["common.search"] = "Cerca",
	["common.auto"] = "Automatico",
	["common.on"] = "Attivo",
	["common.off"] = "Disattivo",
	["common.yes"] = "Sì",
	["common.no"] = "No",
	["common.unavailable"] = "Non disponibile",
	["common.loading"] = "Caricamento…",
	["tab.dashboard"] = "Pannello",
	["tab.components"] = "Componenti UI",
	["tab.appearance"] = "Aspetto",
	["tab.themes"] = "Studio temi",
	["tab.animations"] = "Studio animazioni",
	["tab.mobile"] = "HUD mobile",
	["tab.configs"] = "Configurazioni",
	["tab.notifications"] = "Notifiche",
	["tab.settings"] = "Impostazioni",
	["tab.about"] = "Informazioni su NexoR",
	["dash.profile"] = "Profilo",
	["dash.account"] = "Informazioni account",
	["dash.userid"] = "ID utente",
	["dash.country"] = "Paese o regione",
	["dash.language"] = "Lingua",
	["dash.rank"] = "Grado",
	["dash.age"] = "Età dell’account",
	["dash.days"] = "%s giorni",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "Badge verificato",
	["dash.input"] = "Comandi",
	["dash.touch"] = "Touch",
	["dash.keyboard"] = "Tastiera e mouse",
	["comp.interactive"] = "Componenti interattivi",
	["comp.info"] = "Componenti informativi",
	["comp.advanced"] = "Componenti avanzati",
	["app.scale"] = "Scala interfaccia",
	["app.windowAlpha"] = "Trasparenza finestra",
	["app.bgAlpha"] = "Trasparenza sfondo",
	["app.borders"] = "Mostra bordi",
	["app.borderColor"] = "Colore bordo",
	["app.radius"] = "Raggio angoli",
	["app.spacing"] = "Spaziatura",
	["app.font"] = "Carattere",
	["app.accent"] = "Colore principale",
	["app.blur"] = "Sfocatura sfondo",
	["app.blurHint"] = "Sfoca tutta la visuale di gioco mentre la finestra è aperta.",
	["theme.theme"] = "Tema",
	["theme.primary"] = "Colore primario",
	["theme.secondary"] = "Colore secondario",
	["theme.background"] = "Sfondo",
	["theme.surface"] = "Sfondo secondario",
	["theme.panel"] = "Sfondo pannelli",
	["theme.element"] = "Sfondo elementi",
	["theme.name"] = "Nome del tema",
	["theme.save"] = "Salva tema",
	["theme.delete"] = "Elimina tema personalizzato",
	["theme.reset"] = "Ripristina tema",
	["theme.saved"] = "Tema salvato",
	["theme.deleted"] = "Tema eliminato",
	["theme.invalid"] = "Inserisci un nuovo nome",
	["theme.preview"] = "Anteprima dal vivo",
	["theme.previewText"] = "Le modifiche si applicano subito a ogni componente.",
	["anim.enable"] = "Animazioni",
	["anim.intensity"] = "Intensità",
	["anim.type"] = "Animazione",
	["anim.duration"] = "Durata",
	["anim.style"] = "Stile di easing",
	["anim.direction"] = "Direzione di easing",
	["anim.typeEnabled"] = "Attiva questa animazione",
	["anim.reset"] = "Ripristina animazioni",
	["mobile.mode"] = "Modalità mobile",
	["mobile.compact"] = "Modalità compatta",
	["mobile.floating"] = "Pulsante mobile",
	["mobile.size"] = "Dimensione pulsante",
	["mobile.resetPos"] = "Ripristina posizione pulsante",
	["mobile.hide"] = "Nascondi finestra",
	["mobile.hint"] = "Trascina il pulsante dove vuoi. Toccalo per mostrare o nascondere la finestra.",
	["config.storage"] = "Archiviazione",
	["config.persistent"] = "Salvato nel tuo account",
	["config.session"] = "Solo per questa sessione. Aggiungi lo script server per conservare i profili.",
	["config.profile"] = "Profilo",
	["config.name"] = "Nome profilo",
	["config.setDefault"] = "Imposta come predefinito",
	["config.autoLoad"] = "Carica il profilo predefinito all’avvio",
	["config.default"] = "Predefinito: %s",
	["config.saved"] = "Profilo salvato",
	["config.loaded"] = "Profilo caricato",
	["config.deleted"] = "Profilo eliminato",
	["config.renamed"] = "Profilo rinominato",
	["config.resetDone"] = "Interfaccia ripristinata",
	["config.defaultSet"] = "Profilo predefinito impostato",
	["config.error"] = "Errore di configurazione",
	["config.deleteAsk"] = "Eliminare il profilo “%s”?",
	["notif.type"] = "Tipo",
	["notif.title"] = "Titolo",
	["notif.description"] = "Descrizione",
	["notif.duration"] = "Durata",
	["notif.position"] = "Posizione",
	["notif.color"] = "Colore personalizzato",
	["notif.history"] = "Cronologia",
	["notif.clear"] = "Cancella tutto",
	["notif.empty"] = "Ancora nessuna notifica",
	["notif.test"] = "Notifica di prova",
	["notif.testBody"] = "Ecco come appariranno le notifiche.",
	["pos.TopRight"] = "In alto a destra",
	["pos.TopLeft"] = "In alto a sinistra",
	["pos.BottomRight"] = "In basso a destra",
	["pos.BottomLeft"] = "In basso a sinistra",
	["type.Success"] = "Successo",
	["type.Error"] = "Errore",
	["type.Warning"] = "Avviso",
	["type.Info"] = "Informazione",
	["type.Custom"] = "Personalizzata",
	["set.general"] = "Generali",
	["set.defaultTheme"] = "Tema predefinito",
	["set.language"] = "Lingua",
	["set.toggleKey"] = "Tasto mostra/nascondi",
	["set.reopen"] = "Chiudi e riapri",
	["set.reset"] = "Ripristina interfaccia",
	["set.resetAsk"] = "Ripristinare tutte le impostazioni?",
	["set.notifications"] = "Notifiche",
	["set.notifEnabled"] = "Mostra notifiche",
	["set.configs"] = "Configurazione",
	["set.openConfigs"] = "Apri configurazioni",
	["about.version"] = "Versione",
	["about.developer"] = "Sviluppatore",
	["about.owner"] = "Proprietario",
	["about.description"] = "Libreria UI per Roblox nera e arancione, con temi, animazioni, dieci lingue e profili.",
	["about.credits"] = "Crediti",
	["about.license"] = "Licenza",
	["about.docs"] = "Documentazione",
	["about.docsText"] = "Nella cartella docs del pacchetto. Documentazione online non ancora disponibile.",
	["window.reopenHint"] = "Premi %s o tocca il pulsante mobile per riaprire.",
	["window.noResults"] = "Nessun componente trovato",
	["comp.callback"] = "Callback ricevuto: %s",
}
end)

-- >>> src/Locales/ja.lua
define("Locales.ja", function(script, require)
-- NexoR locale: ja. Generated by tools/build_locales.py.
return {
	["common.ok"] = "OK",
	["common.cancel"] = "キャンセル",
	["common.confirm"] = "確認",
	["common.close"] = "閉じる",
	["common.reset"] = "リセット",
	["common.save"] = "保存",
	["common.load"] = "読み込み",
	["common.delete"] = "削除",
	["common.rename"] = "名前を変更",
	["common.send"] = "送信",
	["common.preview"] = "プレビュー",
	["common.search"] = "検索",
	["common.auto"] = "自動",
	["common.on"] = "オン",
	["common.off"] = "オフ",
	["common.yes"] = "はい",
	["common.no"] = "いいえ",
	["common.unavailable"] = "利用不可",
	["common.loading"] = "読み込み中…",
	["tab.dashboard"] = "ダッシュボード",
	["tab.components"] = "UIコンポーネント",
	["tab.appearance"] = "外観",
	["tab.themes"] = "テーマスタジオ",
	["tab.animations"] = "アニメーションスタジオ",
	["tab.mobile"] = "モバイルHUD",
	["tab.configs"] = "設定プロファイル",
	["tab.notifications"] = "通知センター",
	["tab.settings"] = "設定",
	["tab.about"] = "NexoRについて",
	["dash.profile"] = "プロフィール",
	["dash.account"] = "アカウント情報",
	["dash.userid"] = "ユーザーID",
	["dash.country"] = "国または地域",
	["dash.language"] = "言語",
	["dash.rank"] = "ランク",
	["dash.age"] = "アカウント日数",
	["dash.days"] = "%s日",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "認証バッジ",
	["dash.input"] = "入力方式",
	["dash.touch"] = "タッチ",
	["dash.keyboard"] = "キーボードとマウス",
	["comp.interactive"] = "操作コンポーネント",
	["comp.info"] = "情報コンポーネント",
	["comp.advanced"] = "高度なコンポーネント",
	["app.scale"] = "UIの大きさ",
	["app.windowAlpha"] = "ウィンドウの透明度",
	["app.bgAlpha"] = "背景の透明度",
	["app.borders"] = "枠線を表示",
	["app.borderColor"] = "枠線の色",
	["app.radius"] = "角の丸み",
	["app.spacing"] = "要素の間隔",
	["app.font"] = "フォント",
	["app.accent"] = "アクセント色",
	["app.blur"] = "背景のぼかし",
	["app.blurHint"] = "ウィンドウを開いている間、ゲーム画面全体をぼかします。",
	["theme.theme"] = "テーマ",
	["theme.primary"] = "メインカラー",
	["theme.secondary"] = "サブカラー",
	["theme.background"] = "背景",
	["theme.surface"] = "サブ背景",
	["theme.panel"] = "パネル背景",
	["theme.element"] = "要素の背景",
	["theme.name"] = "テーマ名",
	["theme.save"] = "テーマを保存",
	["theme.delete"] = "カスタムテーマを削除",
	["theme.reset"] = "テーマをリセット",
	["theme.saved"] = "テーマを保存しました",
	["theme.deleted"] = "テーマを削除しました",
	["theme.invalid"] = "新しいテーマ名を入力してください",
	["theme.preview"] = "ライブプレビュー",
	["theme.previewText"] = "変更はすべてのコンポーネントにすぐ反映されます。",
	["anim.enable"] = "アニメーション",
	["anim.intensity"] = "強さ",
	["anim.type"] = "対象",
	["anim.duration"] = "長さ",
	["anim.style"] = "イージング形式",
	["anim.direction"] = "イージング方向",
	["anim.typeEnabled"] = "このアニメーションを有効化",
	["anim.reset"] = "アニメーションをリセット",
	["mobile.mode"] = "モバイルモード",
	["mobile.compact"] = "コンパクトモード",
	["mobile.floating"] = "フローティングボタン",
	["mobile.size"] = "ボタンの大きさ",
	["mobile.resetPos"] = "ボタン位置をリセット",
	["mobile.hide"] = "ウィンドウを隠す",
	["mobile.hint"] = "ボタンは自由に移動できます。タップでウィンドウを表示/非表示にします。",
	["config.storage"] = "保存先",
	["config.persistent"] = "アカウントに保存されます",
	["config.session"] = "このセッションのみです。保持するにはサーバースクリプトを追加してください。",
	["config.profile"] = "プロファイル",
	["config.name"] = "プロファイル名",
	["config.setDefault"] = "既定にする",
	["config.autoLoad"] = "起動時に既定を読み込む",
	["config.default"] = "既定: %s",
	["config.saved"] = "保存しました",
	["config.loaded"] = "読み込みました",
	["config.deleted"] = "削除しました",
	["config.renamed"] = "名前を変更しました",
	["config.resetDone"] = "リセットしました",
	["config.defaultSet"] = "既定を設定しました",
	["config.error"] = "設定エラー",
	["config.deleteAsk"] = "「%s」を削除しますか？",
	["notif.type"] = "種類",
	["notif.title"] = "タイトル",
	["notif.description"] = "説明",
	["notif.duration"] = "表示時間",
	["notif.position"] = "表示位置",
	["notif.color"] = "カスタム色",
	["notif.history"] = "履歴",
	["notif.clear"] = "すべて消去",
	["notif.empty"] = "通知はまだありません",
	["notif.test"] = "テスト通知",
	["notif.testBody"] = "通知はこのように表示されます。",
	["pos.TopRight"] = "右上",
	["pos.TopLeft"] = "左上",
	["pos.BottomRight"] = "右下",
	["pos.BottomLeft"] = "左下",
	["type.Success"] = "成功",
	["type.Error"] = "エラー",
	["type.Warning"] = "警告",
	["type.Info"] = "情報",
	["type.Custom"] = "カスタム",
	["set.general"] = "全般",
	["set.defaultTheme"] = "既定のテーマ",
	["set.language"] = "言語",
	["set.toggleKey"] = "表示切り替えキー",
	["set.reopen"] = "閉じて再表示",
	["set.reset"] = "UIをリセット",
	["set.resetAsk"] = "すべての設定を初期化しますか？",
	["set.notifications"] = "通知",
	["set.notifEnabled"] = "通知を表示",
	["set.configs"] = "構成",
	["set.openConfigs"] = "設定プロファイルを開く",
	["about.version"] = "バージョン",
	["about.developer"] = "開発者",
	["about.owner"] = "所有者",
	["about.description"] = "テーマ、アニメーション、10言語、設定プロファイルを備えた黒とオレンジのRoblox向けUIライブラリです。",
	["about.credits"] = "クレジット",
	["about.license"] = "ライセンス",
	["about.docs"] = "ドキュメント",
	["about.docsText"] = "パッケージのdocsフォルダーにあります。オンライン版はまだありません。",
	["window.reopenHint"] = "%sキーかフローティングボタンで再表示できます。",
	["window.noResults"] = "該当する項目がありません",
	["comp.callback"] = "コールバックを受信: %s",
}
end)

-- >>> src/Locales/ko.lua
define("Locales.ko", function(script, require)
-- NexoR locale: ko. Generated by tools/build_locales.py.
return {
	["common.ok"] = "확인",
	["common.cancel"] = "취소",
	["common.confirm"] = "확인",
	["common.close"] = "닫기",
	["common.reset"] = "초기화",
	["common.save"] = "저장",
	["common.load"] = "불러오기",
	["common.delete"] = "삭제",
	["common.rename"] = "이름 변경",
	["common.send"] = "보내기",
	["common.preview"] = "미리보기",
	["common.search"] = "검색",
	["common.auto"] = "자동",
	["common.on"] = "켬",
	["common.off"] = "끔",
	["common.yes"] = "예",
	["common.no"] = "아니요",
	["common.unavailable"] = "사용할 수 없음",
	["common.loading"] = "불러오는 중…",
	["tab.dashboard"] = "대시보드",
	["tab.components"] = "UI 구성 요소",
	["tab.appearance"] = "모양",
	["tab.themes"] = "테마 스튜디오",
	["tab.animations"] = "애니메이션 스튜디오",
	["tab.mobile"] = "모바일 HUD",
	["tab.configs"] = "구성 관리자",
	["tab.notifications"] = "알림 센터",
	["tab.settings"] = "설정",
	["tab.about"] = "NexoR 정보",
	["dash.profile"] = "프로필",
	["dash.account"] = "계정 정보",
	["dash.userid"] = "사용자 ID",
	["dash.country"] = "국가 또는 지역",
	["dash.language"] = "언어",
	["dash.rank"] = "등급",
	["dash.age"] = "계정 생성 기간",
	["dash.days"] = "%s일",
	["dash.premium"] = "Roblox 프리미엄",
	["dash.verified"] = "인증 배지",
	["dash.input"] = "입력 방식",
	["dash.touch"] = "터치",
	["dash.keyboard"] = "키보드와 마우스",
	["comp.interactive"] = "상호작용 구성 요소",
	["comp.info"] = "정보 구성 요소",
	["comp.advanced"] = "고급 구성 요소",
	["app.scale"] = "UI 크기",
	["app.windowAlpha"] = "창 투명도",
	["app.bgAlpha"] = "배경 투명도",
	["app.borders"] = "테두리 표시",
	["app.borderColor"] = "테두리 색상",
	["app.radius"] = "모서리 둥글기",
	["app.spacing"] = "요소 간격",
	["app.font"] = "글꼴",
	["app.accent"] = "강조 색상",
	["app.blur"] = "배경 흐림",
	["app.blurHint"] = "창이 열려 있는 동안 게임 화면 전체를 흐리게 합니다.",
	["theme.theme"] = "테마",
	["theme.primary"] = "기본 색상",
	["theme.secondary"] = "보조 색상",
	["theme.background"] = "배경",
	["theme.surface"] = "보조 배경",
	["theme.panel"] = "패널 배경",
	["theme.element"] = "요소 배경",
	["theme.name"] = "테마 이름",
	["theme.save"] = "테마 저장",
	["theme.delete"] = "사용자 테마 삭제",
	["theme.reset"] = "테마 초기화",
	["theme.saved"] = "테마를 저장했습니다",
	["theme.deleted"] = "테마를 삭제했습니다",
	["theme.invalid"] = "새 테마 이름을 입력하세요",
	["theme.preview"] = "실시간 미리보기",
	["theme.previewText"] = "변경 사항은 모든 구성 요소에 바로 적용됩니다.",
	["anim.enable"] = "애니메이션",
	["anim.intensity"] = "강도",
	["anim.type"] = "애니메이션 종류",
	["anim.duration"] = "지속 시간",
	["anim.style"] = "이징 스타일",
	["anim.direction"] = "이징 방향",
	["anim.typeEnabled"] = "이 애니메이션 사용",
	["anim.reset"] = "애니메이션 초기화",
	["mobile.mode"] = "모바일 모드",
	["mobile.compact"] = "간략 모드",
	["mobile.floating"] = "플로팅 버튼",
	["mobile.size"] = "버튼 크기",
	["mobile.resetPos"] = "버튼 위치 초기화",
	["mobile.hide"] = "창 숨기기",
	["mobile.hint"] = "버튼을 원하는 곳으로 끌어 놓으세요. 누르면 창을 열고 닫습니다.",
	["config.storage"] = "저장소",
	["config.persistent"] = "계정에 저장됩니다",
	["config.session"] = "이번 세션에만 유지됩니다. 저장하려면 서버 스크립트를 추가하세요.",
	["config.profile"] = "프로필",
	["config.name"] = "프로필 이름",
	["config.setDefault"] = "기본값으로 설정",
	["config.autoLoad"] = "시작할 때 기본 프로필 불러오기",
	["config.default"] = "기본값: %s",
	["config.saved"] = "프로필을 저장했습니다",
	["config.loaded"] = "프로필을 불러왔습니다",
	["config.deleted"] = "프로필을 삭제했습니다",
	["config.renamed"] = "이름을 변경했습니다",
	["config.resetDone"] = "초기화했습니다",
	["config.defaultSet"] = "기본 프로필을 설정했습니다",
	["config.error"] = "구성 오류",
	["config.deleteAsk"] = "“%s” 프로필을 삭제할까요?",
	["notif.type"] = "유형",
	["notif.title"] = "제목",
	["notif.description"] = "설명",
	["notif.duration"] = "표시 시간",
	["notif.position"] = "위치",
	["notif.color"] = "사용자 색상",
	["notif.history"] = "기록",
	["notif.clear"] = "모두 지우기",
	["notif.empty"] = "아직 알림이 없습니다",
	["notif.test"] = "테스트 알림",
	["notif.testBody"] = "알림은 이렇게 표시됩니다.",
	["pos.TopRight"] = "오른쪽 위",
	["pos.TopLeft"] = "왼쪽 위",
	["pos.BottomRight"] = "오른쪽 아래",
	["pos.BottomLeft"] = "왼쪽 아래",
	["type.Success"] = "성공",
	["type.Error"] = "오류",
	["type.Warning"] = "경고",
	["type.Info"] = "정보",
	["type.Custom"] = "사용자 지정",
	["set.general"] = "일반",
	["set.defaultTheme"] = "기본 테마",
	["set.language"] = "언어",
	["set.toggleKey"] = "표시/숨김 키",
	["set.reopen"] = "닫았다가 다시 열기",
	["set.reset"] = "UI 초기화",
	["set.resetAsk"] = "모든 설정을 초기화할까요?",
	["set.notifications"] = "알림",
	["set.notifEnabled"] = "알림 표시",
	["set.configs"] = "구성",
	["set.openConfigs"] = "구성 관리자 열기",
	["about.version"] = "버전",
	["about.developer"] = "개발자",
	["about.owner"] = "소유자",
	["about.description"] = "테마, 애니메이션, 10개 언어, 구성 프로필을 갖춘 검정·주황 Roblox UI 라이브러리입니다.",
	["about.credits"] = "크레딧",
	["about.license"] = "라이선스",
	["about.docs"] = "문서",
	["about.docsText"] = "패키지의 docs 폴더에 있습니다. 온라인 문서는 아직 없습니다.",
	["window.reopenHint"] = "%s 키나 플로팅 버튼으로 다시 열 수 있습니다.",
	["window.noResults"] = "일치하는 항목이 없습니다",
	["comp.callback"] = "콜백 수신: %s",
}
end)

-- >>> src/Locales/pt.lua
define("Locales.pt", function(script, require)
-- NexoR locale: pt. Generated by tools/build_locales.py.
return {
	["common.ok"] = "OK",
	["common.cancel"] = "Cancelar",
	["common.confirm"] = "Confirmar",
	["common.close"] = "Fechar",
	["common.reset"] = "Redefinir",
	["common.save"] = "Salvar",
	["common.load"] = "Carregar",
	["common.delete"] = "Excluir",
	["common.rename"] = "Renomear",
	["common.send"] = "Enviar",
	["common.preview"] = "Visualizar",
	["common.search"] = "Pesquisar",
	["common.auto"] = "Automático",
	["common.on"] = "Ligado",
	["common.off"] = "Desligado",
	["common.yes"] = "Sim",
	["common.no"] = "Não",
	["common.unavailable"] = "Indisponível",
	["common.loading"] = "Carregando…",
	["tab.dashboard"] = "Painel",
	["tab.components"] = "Componentes de UI",
	["tab.appearance"] = "Aparência",
	["tab.themes"] = "Estúdio de temas",
	["tab.animations"] = "Estúdio de animação",
	["tab.mobile"] = "HUD móvel",
	["tab.configs"] = "Configurações",
	["tab.notifications"] = "Notificações",
	["tab.settings"] = "Definições",
	["tab.about"] = "Sobre o NexoR",
	["dash.profile"] = "Perfil",
	["dash.account"] = "Informações da conta",
	["dash.userid"] = "ID do usuário",
	["dash.country"] = "País ou região",
	["dash.language"] = "Idioma",
	["dash.rank"] = "Cargo",
	["dash.age"] = "Idade da conta",
	["dash.days"] = "%s dias",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "Selo verificado",
	["dash.input"] = "Entrada",
	["dash.touch"] = "Toque",
	["dash.keyboard"] = "Teclado e mouse",
	["comp.interactive"] = "Componentes interativos",
	["comp.info"] = "Componentes informativos",
	["comp.advanced"] = "Componentes avançados",
	["app.scale"] = "Escala da interface",
	["app.windowAlpha"] = "Transparência da janela",
	["app.bgAlpha"] = "Transparência do fundo",
	["app.borders"] = "Mostrar bordas",
	["app.borderColor"] = "Cor da borda",
	["app.radius"] = "Raio dos cantos",
	["app.spacing"] = "Espaçamento",
	["app.font"] = "Fonte",
	["app.accent"] = "Cor de destaque",
	["app.blur"] = "Desfoque de fundo",
	["app.blurHint"] = "Desfoca toda a visão do jogo enquanto a janela está aberta.",
	["theme.theme"] = "Tema",
	["theme.primary"] = "Cor principal",
	["theme.secondary"] = "Cor secundária",
	["theme.background"] = "Fundo",
	["theme.surface"] = "Fundo secundário",
	["theme.panel"] = "Fundo dos painéis",
	["theme.element"] = "Fundo dos elementos",
	["theme.name"] = "Nome do tema",
	["theme.save"] = "Salvar tema",
	["theme.delete"] = "Excluir tema personalizado",
	["theme.reset"] = "Redefinir tema",
	["theme.saved"] = "Tema salvo",
	["theme.deleted"] = "Tema excluído",
	["theme.invalid"] = "Digite um novo nome de tema",
	["theme.preview"] = "Prévia ao vivo",
	["theme.previewText"] = "As mudanças se aplicam na hora a todos os componentes.",
	["anim.enable"] = "Animações",
	["anim.intensity"] = "Intensidade",
	["anim.type"] = "Animação",
	["anim.duration"] = "Duração",
	["anim.style"] = "Estilo de easing",
	["anim.direction"] = "Direção do easing",
	["anim.typeEnabled"] = "Ativar esta animação",
	["anim.reset"] = "Redefinir animações",
	["mobile.mode"] = "Modo móvel",
	["mobile.compact"] = "Modo compacto",
	["mobile.floating"] = "Botão flutuante",
	["mobile.size"] = "Tamanho do botão",
	["mobile.resetPos"] = "Redefinir posição do botão",
	["mobile.hide"] = "Ocultar janela",
	["mobile.hint"] = "Arraste o botão flutuante para onde quiser. Toque para mostrar ou ocultar a janela.",
	["config.storage"] = "Armazenamento",
	["config.persistent"] = "Salvo na sua conta",
	["config.session"] = "Somente nesta sessão. Adicione o script de servidor para manter os perfis.",
	["config.profile"] = "Perfil",
	["config.name"] = "Nome do perfil",
	["config.setDefault"] = "Definir como padrão",
	["config.autoLoad"] = "Carregar perfil padrão ao iniciar",
	["config.default"] = "Padrão: %s",
	["config.saved"] = "Perfil salvo",
	["config.loaded"] = "Perfil carregado",
	["config.deleted"] = "Perfil excluído",
	["config.renamed"] = "Perfil renomeado",
	["config.resetDone"] = "Interface redefinida",
	["config.defaultSet"] = "Perfil padrão definido",
	["config.error"] = "Erro de configuração",
	["config.deleteAsk"] = "Excluir o perfil “%s”?",
	["notif.type"] = "Tipo",
	["notif.title"] = "Título",
	["notif.description"] = "Descrição",
	["notif.duration"] = "Duração",
	["notif.position"] = "Posição",
	["notif.color"] = "Cor personalizada",
	["notif.history"] = "Histórico",
	["notif.clear"] = "Limpar tudo",
	["notif.empty"] = "Nenhuma notificação ainda",
	["notif.test"] = "Notificação de teste",
	["notif.testBody"] = "É assim que suas notificações vão aparecer.",
	["pos.TopRight"] = "Superior direita",
	["pos.TopLeft"] = "Superior esquerda",
	["pos.BottomRight"] = "Inferior direita",
	["pos.BottomLeft"] = "Inferior esquerda",
	["type.Success"] = "Sucesso",
	["type.Error"] = "Erro",
	["type.Warning"] = "Aviso",
	["type.Info"] = "Informação",
	["type.Custom"] = "Personalizada",
	["set.general"] = "Geral",
	["set.defaultTheme"] = "Tema padrão",
	["set.language"] = "Idioma",
	["set.toggleKey"] = "Tecla para mostrar ou ocultar",
	["set.reopen"] = "Fechar e reabrir",
	["set.reset"] = "Redefinir interface",
	["set.resetAsk"] = "Redefinir todas as definições?",
	["set.notifications"] = "Notificações",
	["set.notifEnabled"] = "Mostrar notificações",
	["set.configs"] = "Configuração",
	["set.openConfigs"] = "Abrir configurações",
	["about.version"] = "Versão",
	["about.developer"] = "Desenvolvedor",
	["about.owner"] = "Proprietário",
	["about.description"] = "Biblioteca de interface para Roblox em preto e laranja, com temas, animações, dez idiomas e perfis.",
	["about.credits"] = "Créditos",
	["about.license"] = "Licença",
	["about.docs"] = "Documentação",
	["about.docsText"] = "Incluída na pasta docs do pacote. Ainda sem documentação online.",
	["window.reopenHint"] = "Pressione %s ou toque no botão flutuante para reabrir.",
	["window.noResults"] = "Nenhum componente encontrado",
	["comp.callback"] = "Callback recebido: %s",
}
end)

-- >>> src/Locales/ru.lua
define("Locales.ru", function(script, require)
-- NexoR locale: ru. Generated by tools/build_locales.py.
return {
	["common.ok"] = "ОК",
	["common.cancel"] = "Отмена",
	["common.confirm"] = "Подтвердить",
	["common.close"] = "Закрыть",
	["common.reset"] = "Сбросить",
	["common.save"] = "Сохранить",
	["common.load"] = "Загрузить",
	["common.delete"] = "Удалить",
	["common.rename"] = "Переименовать",
	["common.send"] = "Отправить",
	["common.preview"] = "Предпросмотр",
	["common.search"] = "Поиск",
	["common.auto"] = "Авто",
	["common.on"] = "Вкл.",
	["common.off"] = "Выкл.",
	["common.yes"] = "Да",
	["common.no"] = "Нет",
	["common.unavailable"] = "Недоступно",
	["common.loading"] = "Загрузка…",
	["tab.dashboard"] = "Главная",
	["tab.components"] = "Компоненты UI",
	["tab.appearance"] = "Внешний вид",
	["tab.themes"] = "Студия тем",
	["tab.animations"] = "Студия анимаций",
	["tab.mobile"] = "Мобильный HUD",
	["tab.configs"] = "Конфигурации",
	["tab.notifications"] = "Уведомления",
	["tab.settings"] = "Настройки",
	["tab.about"] = "О NexoR",
	["dash.profile"] = "Профиль",
	["dash.account"] = "Об аккаунте",
	["dash.userid"] = "ID пользователя",
	["dash.country"] = "Страна или регион",
	["dash.language"] = "Язык",
	["dash.rank"] = "Ранг",
	["dash.age"] = "Возраст аккаунта",
	["dash.days"] = "%s дн.",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "Значок проверки",
	["dash.input"] = "Управление",
	["dash.touch"] = "Сенсорное",
	["dash.keyboard"] = "Клавиатура и мышь",
	["comp.interactive"] = "Интерактивные компоненты",
	["comp.info"] = "Информационные компоненты",
	["comp.advanced"] = "Расширенные компоненты",
	["app.scale"] = "Масштаб интерфейса",
	["app.windowAlpha"] = "Прозрачность окна",
	["app.bgAlpha"] = "Прозрачность фона",
	["app.borders"] = "Показывать рамки",
	["app.borderColor"] = "Цвет рамки",
	["app.radius"] = "Скругление углов",
	["app.spacing"] = "Отступы",
	["app.font"] = "Шрифт",
	["app.accent"] = "Акцентный цвет",
	["app.blur"] = "Размытие фона",
	["app.blurHint"] = "Размывает весь игровой вид, пока окно открыто.",
	["theme.theme"] = "Тема",
	["theme.primary"] = "Основной цвет",
	["theme.secondary"] = "Дополнительный цвет",
	["theme.background"] = "Фон",
	["theme.surface"] = "Вторичный фон",
	["theme.panel"] = "Фон панелей",
	["theme.element"] = "Фон элементов",
	["theme.name"] = "Название темы",
	["theme.save"] = "Сохранить тему",
	["theme.delete"] = "Удалить свою тему",
	["theme.reset"] = "Сбросить тему",
	["theme.saved"] = "Тема сохранена",
	["theme.deleted"] = "Тема удалена",
	["theme.invalid"] = "Введите новое название",
	["theme.preview"] = "Предпросмотр",
	["theme.previewText"] = "Изменения сразу применяются ко всем компонентам.",
	["anim.enable"] = "Анимации",
	["anim.intensity"] = "Интенсивность",
	["anim.type"] = "Анимация",
	["anim.duration"] = "Длительность",
	["anim.style"] = "Стиль сглаживания",
	["anim.direction"] = "Направление сглаживания",
	["anim.typeEnabled"] = "Включить эту анимацию",
	["anim.reset"] = "Сбросить анимации",
	["mobile.mode"] = "Мобильный режим",
	["mobile.compact"] = "Компактный режим",
	["mobile.floating"] = "Плавающая кнопка",
	["mobile.size"] = "Размер кнопки",
	["mobile.resetPos"] = "Сбросить положение кнопки",
	["mobile.hide"] = "Скрыть окно",
	["mobile.hint"] = "Перетащите кнопку в любое место. Нажмите, чтобы показать или скрыть окно.",
	["config.storage"] = "Хранилище",
	["config.persistent"] = "Сохраняется в аккаунте",
	["config.session"] = "Только на эту сессию. Добавьте серверный скрипт, чтобы сохранять профили.",
	["config.profile"] = "Профиль",
	["config.name"] = "Имя профиля",
	["config.setDefault"] = "Сделать основным",
	["config.autoLoad"] = "Загружать основной профиль при запуске",
	["config.default"] = "Основной: %s",
	["config.saved"] = "Профиль сохранён",
	["config.loaded"] = "Профиль загружен",
	["config.deleted"] = "Профиль удалён",
	["config.renamed"] = "Профиль переименован",
	["config.resetDone"] = "Интерфейс сброшен",
	["config.defaultSet"] = "Основной профиль выбран",
	["config.error"] = "Ошибка конфигурации",
	["config.deleteAsk"] = "Удалить профиль «%s»?",
	["notif.type"] = "Тип",
	["notif.title"] = "Заголовок",
	["notif.description"] = "Описание",
	["notif.duration"] = "Длительность",
	["notif.position"] = "Положение",
	["notif.color"] = "Свой цвет",
	["notif.history"] = "История",
	["notif.clear"] = "Очистить всё",
	["notif.empty"] = "Уведомлений пока нет",
	["notif.test"] = "Тестовое уведомление",
	["notif.testBody"] = "Так будут выглядеть ваши уведомления.",
	["pos.TopRight"] = "Сверху справа",
	["pos.TopLeft"] = "Сверху слева",
	["pos.BottomRight"] = "Снизу справа",
	["pos.BottomLeft"] = "Снизу слева",
	["type.Success"] = "Успех",
	["type.Error"] = "Ошибка",
	["type.Warning"] = "Предупреждение",
	["type.Info"] = "Информация",
	["type.Custom"] = "Своё",
	["set.general"] = "Общие",
	["set.defaultTheme"] = "Тема по умолчанию",
	["set.language"] = "Язык",
	["set.toggleKey"] = "Клавиша показа/скрытия",
	["set.reopen"] = "Закрыть и открыть",
	["set.reset"] = "Сбросить интерфейс",
	["set.resetAsk"] = "Сбросить все настройки?",
	["set.notifications"] = "Уведомления",
	["set.notifEnabled"] = "Показывать уведомления",
	["set.configs"] = "Конфигурация",
	["set.openConfigs"] = "Открыть конфигурации",
	["about.version"] = "Версия",
	["about.developer"] = "Разработчик",
	["about.owner"] = "Владелец",
	["about.description"] = "Чёрно-оранжевая UI-библиотека для Roblox: темы, анимации, десять языков и профили.",
	["about.credits"] = "Благодарности",
	["about.license"] = "Лицензия",
	["about.docs"] = "Документация",
	["about.docsText"] = "В папке docs пакета. Онлайн-документации пока нет.",
	["window.reopenHint"] = "Нажмите %s или плавающую кнопку, чтобы открыть.",
	["window.noResults"] = "Ничего не найдено",
	["comp.callback"] = "Получен callback: %s",
}
end)

-- >>> src/Locales/zh.lua
define("Locales.zh", function(script, require)
-- NexoR locale: zh. Generated by tools/build_locales.py.
return {
	["common.ok"] = "确定",
	["common.cancel"] = "取消",
	["common.confirm"] = "确认",
	["common.close"] = "关闭",
	["common.reset"] = "重置",
	["common.save"] = "保存",
	["common.load"] = "加载",
	["common.delete"] = "删除",
	["common.rename"] = "重命名",
	["common.send"] = "发送",
	["common.preview"] = "预览",
	["common.search"] = "搜索",
	["common.auto"] = "自动",
	["common.on"] = "开",
	["common.off"] = "关",
	["common.yes"] = "是",
	["common.no"] = "否",
	["common.unavailable"] = "不可用",
	["common.loading"] = "加载中…",
	["tab.dashboard"] = "仪表板",
	["tab.components"] = "界面组件",
	["tab.appearance"] = "外观",
	["tab.themes"] = "主题工作室",
	["tab.animations"] = "动画工作室",
	["tab.mobile"] = "移动端 HUD",
	["tab.configs"] = "配置管理",
	["tab.notifications"] = "通知中心",
	["tab.settings"] = "设置",
	["tab.about"] = "关于 NexoR",
	["dash.profile"] = "个人资料",
	["dash.account"] = "账户信息",
	["dash.userid"] = "用户 ID",
	["dash.country"] = "国家或地区",
	["dash.language"] = "语言",
	["dash.rank"] = "等级",
	["dash.age"] = "账户天数",
	["dash.days"] = "%s 天",
	["dash.premium"] = "Roblox Premium",
	["dash.verified"] = "认证徽章",
	["dash.input"] = "输入方式",
	["dash.touch"] = "触控",
	["dash.keyboard"] = "键盘和鼠标",
	["comp.interactive"] = "交互组件",
	["comp.info"] = "信息组件",
	["comp.advanced"] = "高级组件",
	["app.scale"] = "界面缩放",
	["app.windowAlpha"] = "窗口透明度",
	["app.bgAlpha"] = "背景透明度",
	["app.borders"] = "显示边框",
	["app.borderColor"] = "边框颜色",
	["app.radius"] = "圆角半径",
	["app.spacing"] = "元素间距",
	["app.font"] = "字体",
	["app.accent"] = "强调色",
	["app.blur"] = "背景模糊",
	["app.blurHint"] = "窗口打开时模糊整个游戏画面。",
	["theme.theme"] = "主题",
	["theme.primary"] = "主色",
	["theme.secondary"] = "辅色",
	["theme.background"] = "背景",
	["theme.surface"] = "次级背景",
	["theme.panel"] = "面板背景",
	["theme.element"] = "元素背景",
	["theme.name"] = "主题名称",
	["theme.save"] = "保存主题",
	["theme.delete"] = "删除自定义主题",
	["theme.reset"] = "重置主题",
	["theme.saved"] = "主题已保存",
	["theme.deleted"] = "主题已删除",
	["theme.invalid"] = "请输入新的主题名称",
	["theme.preview"] = "实时预览",
	["theme.previewText"] = "更改会立即应用到所有组件。",
	["anim.enable"] = "动画",
	["anim.intensity"] = "强度",
	["anim.type"] = "动画类型",
	["anim.duration"] = "时长",
	["anim.style"] = "缓动样式",
	["anim.direction"] = "缓动方向",
	["anim.typeEnabled"] = "启用此动画",
	["anim.reset"] = "重置动画",
	["mobile.mode"] = "移动模式",
	["mobile.compact"] = "紧凑模式",
	["mobile.floating"] = "悬浮按钮",
	["mobile.size"] = "按钮大小",
	["mobile.resetPos"] = "重置按钮位置",
	["mobile.hide"] = "隐藏窗口",
	["mobile.hint"] = "可将悬浮按钮拖到任意位置，点按即可显示或隐藏窗口。",
	["config.storage"] = "存储",
	["config.persistent"] = "保存到你的账户",
	["config.session"] = "仅本次会话有效。添加服务器脚本即可长期保存。",
	["config.profile"] = "配置档",
	["config.name"] = "配置名称",
	["config.setDefault"] = "设为默认",
	["config.autoLoad"] = "启动时加载默认配置",
	["config.default"] = "默认：%s",
	["config.saved"] = "配置已保存",
	["config.loaded"] = "配置已加载",
	["config.deleted"] = "配置已删除",
	["config.renamed"] = "配置已重命名",
	["config.resetDone"] = "界面已重置",
	["config.defaultSet"] = "已设置默认配置",
	["config.error"] = "配置错误",
	["config.deleteAsk"] = "删除配置“%s”？",
	["notif.type"] = "类型",
	["notif.title"] = "标题",
	["notif.description"] = "描述",
	["notif.duration"] = "持续时间",
	["notif.position"] = "位置",
	["notif.color"] = "自定义颜色",
	["notif.history"] = "历史记录",
	["notif.clear"] = "全部清除",
	["notif.empty"] = "暂无通知",
	["notif.test"] = "测试通知",
	["notif.testBody"] = "通知将以这种样式显示。",
	["pos.TopRight"] = "右上",
	["pos.TopLeft"] = "左上",
	["pos.BottomRight"] = "右下",
	["pos.BottomLeft"] = "左下",
	["type.Success"] = "成功",
	["type.Error"] = "错误",
	["type.Warning"] = "警告",
	["type.Info"] = "信息",
	["type.Custom"] = "自定义",
	["set.general"] = "常规",
	["set.defaultTheme"] = "默认主题",
	["set.language"] = "语言",
	["set.toggleKey"] = "显示/隐藏按键",
	["set.reopen"] = "关闭并重新打开",
	["set.reset"] = "重置界面",
	["set.resetAsk"] = "将所有设置恢复默认？",
	["set.notifications"] = "通知",
	["set.notifEnabled"] = "显示通知",
	["set.configs"] = "配置",
	["set.openConfigs"] = "打开配置管理",
	["about.version"] = "版本",
	["about.developer"] = "开发者",
	["about.owner"] = "所有者",
	["about.description"] = "黑橙配色的 Roblox 界面库，支持主题、动画、十种语言和配置档。",
	["about.credits"] = "鸣谢",
	["about.license"] = "许可",
	["about.docs"] = "文档",
	["about.docsText"] = "位于软件包的 docs 文件夹中，暂无在线文档。",
	["window.reopenHint"] = "按 %s 或点按悬浮按钮重新打开。",
	["window.noResults"] = "没有匹配的组件",
	["comp.callback"] = "收到回调：%s",
}
end)

-- >>> src/Pages/init.lua
define("Pages", function(script, require)
-- NexoR | Pages | Origin: original NexoR module. Built-in tabs, in order.
local PAGES = {
	{ "Dashboard", "tab.dashboard", "home", "Dashboard" },
	{ "UI Components", "tab.components", "grid", "UIComponents" },
	{ "Appearance", "tab.appearance", "sliders", "Appearance" },
	{ "Theme Studio", "tab.themes", "palette", "ThemeStudio" },
	{ "Animation Studio", "tab.animations", "motion", "AnimationStudio" },
	{ "Mobile HUD", "tab.mobile", "phone", "MobileHUD" },
	{ "Configuration Manager", "tab.configs", "save", "ConfigurationManager" },
	{ "Notification Center", "tab.notifications", "bell", "NotificationCenter" },
	{ "Settings", "tab.settings", "gear", "Settings" },
	{ "About NexoR", "tab.about", "info", "About" },
}

local builders = {}
for _, page in ipairs(PAGES) do
	builders[page[4]] = require(script[page[4]])
end

return function(window)
	for order, page in ipairs(PAGES) do
		local tab = window.Navigation:AddTab({ Id = string.lower(page[1]), Name = page[1], NameKey = page[2], Icon = page[3], Order = order })
		builders[page[4]](window, tab)
	end
end
end)

-- >>> src/Pages/About.lua
define("Pages.About", function(script, require)
local Root = script.Parent.Parent
local Creator = require(Root.Core.Creator)
local UI = require(Root.Core.UI)
local Base = require(Root.Components.Base)

return function(window, tab)
	local ctx = window.ctx
	local brand = Base.create(ctx, tab, {}, { kind = "Brand" })
	local row = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 1, Parent = brand.Instance })
	window:BrandMark(row, 64)
	UI.label(ctx, { Text = "NexoR", Position = UDim2.fromOffset(78, 10), Size = UDim2.new(1, -78, 0, 26), TextSize = 24, Parent = row }, "Text", "FontBold")
	UI.label(ctx, { Text = "Designed by Omartf14.", Position = UDim2.fromOffset(78, 38), Size = UDim2.new(1, -78, 0, 16), TextSize = 13, Parent = row }, "Light", "FontMedium")
	brand.SearchExtra = function()
		return "nexor omartf14"
	end

	tab:CreateInfoPanel({ Items = {
		{ LabelKey = "about.version", Value = window.Library.Version },
		{ LabelKey = "about.developer", Value = "Omartf14" },
		{ LabelKey = "about.owner", Value = "Omartf14" },
	} })
	tab:CreateParagraph({ ContentKey = "about.description" })
	tab:CreateParagraph({ TitleKey = "about.credits", Content = "Architecture reference: WindUI v1.6.66 by Footagesus (MIT), github.com/Footagesus/WindUI. NexoR's code is original; no WindUI code is included." })
	tab:CreateParagraph({ TitleKey = "about.license", Content = "© 2026 Omartf14. All rights reserved. See LICENSE and THIRD_PARTY_NOTICES.md." })
	tab:CreateParagraph({ TitleKey = "about.docs", ContentKey = "about.docsText" })
	tab:CreateLabel({ Text = "NexoR — Designed by Omartf14." })
end
end)

-- >>> src/Pages/AnimationStudio.lua
define("Pages.AnimationStudio", function(script, require)
local Root = script.Parent.Parent
local Creator = require(Root.Core.Creator)
local UI = require(Root.Core.UI)
local Animations = require(Root.Core.Animations)
local Base = require(Root.Components.Base)

return function(window, tab)
	local ctx = window.ctx
	local anim = ctx.anim
	local selected = "WindowOpen"
	local function setting()
		return anim.Settings[selected]
	end

	window:Sync(tab:CreateToggle({ NameKey = "anim.enable", Callback = function(v)
		anim:SetEnabled(v)
		window:_changed()
	end }), function()
		return anim.Enabled
	end)
	window:Sync(tab:CreateSlider({ NameKey = "anim.intensity", Min = 0, Max = 200, Increment = 10, Suffix = "%", Callback = function(v)
		anim:SetIntensity(v / 100)
	end }), function()
		return anim.Intensity * 100
	end)
	tab:CreateDropdown({ NameKey = "anim.type", Options = Animations.Types, Default = selected, Callback = function(v)
		selected = v
		window:RefreshControls()
	end })
	window:Sync(tab:CreateSlider({ NameKey = "anim.duration", Min = 0, Max = 1.5, Increment = 0.01, Suffix = "s", Callback = function(v)
		anim:Set(selected, "Duration", v)
	end }), function()
		return setting().Duration
	end)
	window:Sync(tab:CreateDropdown({ NameKey = "anim.style", Options = Animations.Styles, Callback = function(v)
		anim:Set(selected, "Style", v)
	end }), function()
		return setting().Style
	end)
	window:Sync(tab:CreateDropdown({ NameKey = "anim.direction", Options = Animations.Directions, Callback = function(v)
		anim:Set(selected, "Direction", v)
	end }), function()
		return setting().Direction
	end)
	window:Sync(tab:CreateToggle({ NameKey = "anim.typeEnabled", Callback = function(v)
		anim:Set(selected, "Enabled", v)
	end }), function()
		return setting().Enabled
	end)

	local card = Base.create(ctx, tab, {}, { kind = "Preview" })
	local stage = Creator.new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card.Instance })
	local box = Creator.new("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(2, 3), Parent = stage })
	ctx.theme:Bind(box, { BackgroundColor3 = "Primary" })
	UI.corner(ctx, box)
	local scale = Creator.new("UIScale", { Parent = box })
	local forward = false
	tab:CreateButton({ NameKey = "common.preview", Callback = function()
		forward = not forward
		local target = forward and UDim2.new(1, -30, 0, 3) or UDim2.fromOffset(2, 3)
		scale.Scale = 1 - anim:Offset(0.4, selected)
		anim:Play(selected, box, { Position = target })
		anim:Play(selected, scale, { Scale = 1 })
	end })
	tab:CreateButton({ NameKey = "anim.reset", Callback = function()
		anim:Reset()
		window:RefreshControls()
	end })
end
end)

-- >>> src/Pages/Appearance.lua
define("Pages.Appearance", function(script, require)
local Themes = require(script.Parent.Parent.Core.Themes)

return function(window, tab)
	local theme = window.ctx.theme

	window:Sync(tab:CreateSlider({ NameKey = "app.scale", Min = 60, Max = 140, Increment = 5, Suffix = "%", ReleaseOnly = true, Callback = function(v)
		window:SetUIScale(v / 100)
	end }), function()
		return window.State.uiScale * 100
	end)

	local function percent(nameKey, key)
		window:Sync(tab:CreateSlider({ NameKey = nameKey, Min = 0, Max = 90, Suffix = "%", Callback = function(v)
			window:SetThemeValue(key, v / 100)
		end }), function()
			return theme.Current[key] * 100
		end)
	end
	percent("app.windowAlpha", "WindowTransparency")
	percent("app.bgAlpha", "BackgroundTransparency")

	window:Sync(tab:CreateToggle({ NameKey = "app.borders", Callback = function(v)
		window:SetThemeValue("BordersVisible", v)
	end }), function()
		return theme.Current.BordersVisible
	end)
	window:Sync(tab:CreateColorPicker({ NameKey = "app.borderColor", Callback = function(c)
		window:SetThemeValue("Border", c)
	end }), function()
		return theme.Current.Border
	end)
	window:Sync(tab:CreateSlider({ NameKey = "app.radius", Min = 0, Max = 20, Callback = function(v)
		window:SetThemeValue("CornerRadius", v)
	end }), function()
		return theme.Current.CornerRadius
	end)
	window:Sync(tab:CreateSlider({ NameKey = "app.spacing", Min = 2, Max = 16, Callback = function(v)
		window:SetThemeValue("Spacing", v)
	end }), function()
		return theme.Current.Spacing
	end)
	window:Sync(tab:CreateDropdown({ NameKey = "app.font", Options = Themes.FontOrder, Callback = function(v)
		window:SetThemeValue("FontFamily", v)
	end }), function()
		return theme.Current.FontFamily
	end)
	window:Sync(tab:CreateColorPicker({ NameKey = "app.accent", Callback = function(c)
		window:SetAccent(c)
	end }), function()
		return theme.Current.Primary
	end)
	window:Sync(tab:CreateToggle({ NameKey = "app.blur", DescriptionKey = "app.blurHint", Callback = function(v)
		window:SetBlur(v)
	end }), function()
		return window.State.blur
	end)
end
end)

-- >>> src/Pages/ConfigurationManager.lua
define("Pages.ConfigurationManager", function(script, require)
local function trim(text)
	return (tostring(text or ""):match("^%s*(.-)%s*$"))
end

return function(window, tab)
	local loc = window.ctx.loc

	local status = tab:CreateParagraph({ TitleKey = "config.storage", Content = "" })
	local profiles = tab:CreateDropdown({ NameKey = "config.profile", Options = {} })
	local nameBox = tab:CreateTextbox({ NameKey = "config.name", Default = "Default", MaxLength = 32 })
	local current = tab:CreateLabel({ Text = "" })
	local autoLoad = tab:CreateToggle({ NameKey = "config.autoLoad", Default = true, Callback = function(v)
		window:SetAutoLoad(v)
		window:_changed()
	end })
	profiles:OnChanged(function(name)
		nameBox:Set(name or "", true)
	end)

	local function report(ok, err, successKey)
		window:Notify({
			Title = loc:Translate(ok and successKey or "config.error"),
			Description = not ok and tostring(err) or "",
			Type = ok and "Success" or "Error",
		})
	end
	local function refresh(select)
		local store = window.Store
		status:Set(loc:Translate(store.Storage.Persistent and "config.persistent" or "config.session"))
		profiles:Refresh(window:ListConfigs())
		if select then
			profiles:Set(select, true)
		end
		current:Set(loc:Translate("config.default", store:GetDefault() or "—"))
		autoLoad:Set(store:GetAutoLoad(), true)
	end
	local function chosen()
		return profiles:Get() or trim(nameBox.Box.Text)
	end

	tab:CreateButton({ NameKey = "common.save", Callback = function()
		local name = trim(nameBox.Box.Text)
		local ok, err = window:SaveConfig(name)
		report(ok, err, "config.saved")
		if ok then
			refresh(name)
		end
	end })
	tab:CreateButton({ NameKey = "common.load", Callback = function()
		local ok, err = window:LoadConfig(chosen())
		report(ok, err, "config.loaded")
	end })
	tab:CreateButton({ NameKey = "common.rename", Callback = function()
		local new = trim(nameBox.Box.Text)
		local ok, err = window:RenameConfig(chosen(), new)
		report(ok, err, "config.renamed")
		if ok then
			refresh(new)
		end
	end })
	tab:CreateButton({ NameKey = "common.delete", Callback = function()
		local name = chosen()
		window:Confirm({ TitleKey = "common.delete", ContentKey = "config.deleteAsk", ContentArgs = { name }, Danger = true, OnConfirm = function()
			local ok, err = window:DeleteConfig(name)
			report(ok, err, "config.deleted")
			refresh()
		end })
	end })
	tab:CreateButton({ NameKey = "config.setDefault", Callback = function()
		local name = chosen()
		local ok, err = window:SetDefaultConfig(name)
		report(ok, err, "config.defaultSet")
		refresh(name)
	end })
	tab:CreateButton({ NameKey = "common.reset", Callback = function()
		window:Confirm({ TitleKey = "common.reset", ContentKey = "set.resetAsk", Danger = true, OnConfirm = function()
			window:ResetInterface()
			window:Notify({ Title = loc:Translate("config.resetDone"), Type = "Success" })
		end })
	end })

	window.StorageChanged:Connect(function()
		task.spawn(refresh)
	end)
	loc.Changed:Connect(function()
		task.spawn(refresh)
	end)
	window:Sync(autoLoad, function()
		return window.Store:GetAutoLoad()
	end)
	refresh()
end
end)

-- >>> src/Pages/Dashboard.lua
define("Pages.Dashboard", function(script, require)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local LocalizationService = game:GetService("LocalizationService")

local Root = script.Parent.Parent
local Creator = require(Root.Core.Creator)
local UI = require(Root.Core.UI)
local RankSystem = require(Root.Core.RankSystem)
local Localization = require(Root.Core.Localization)
local Base = require(Root.Components.Base)
local Ranks = require(Root.Config.Ranks)
local AboutMe = require(Root.Config.AboutMe)

return function(window, tab)
	local ctx = window.ctx
	local theme = ctx.theme
	local player = Players.LocalPlayer

	-- Profile card: avatar, username + rank badge on one row, display name below.
	local card = Base.create(ctx, tab, {}, { kind = "Profile" })
	local row = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 1, Parent = card.Instance })
	local avatar = Creator.new("ImageLabel", { Name = "Avatar", Size = UDim2.fromOffset(64, 64), BackgroundTransparency = 0, Parent = row })
	theme:Bind(avatar, { BackgroundColor3 = "Panel" })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = avatar })
	local ring = Creator.new("UIStroke", { Thickness = 2, Parent = avatar })
	theme:Bind(ring, { Color = "Primary" })
	if player then
		avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"
	end

	local names = Creator.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(78, 9), Size = UDim2.new(1, -78, 0, 46), Parent = row })
	local nameRow = Creator.new("Frame", { Name = "NameRow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), Parent = names })
	Creator.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = nameRow })
	local username = UI.label(ctx, { Name = "Username", Text = player and player.Name or "—", Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, TextSize = 18, LayoutOrder = 1, Parent = nameRow }, "Text", "FontBold")
	local badge = Base.pill(ctx, nameRow, "…", RankSystem.Style("No Member").Color, false)
	badge.Instance.LayoutOrder = 2
	UI.label(ctx, { Name = "DisplayName", Text = player and player.DisplayName or "—", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 18), TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Parent = names }, "SubText", "Font")
	card.SearchExtra = function()
		return username.Text
	end
	window.RankBadge = badge

	local function loading(loc)
		return loc:Translate("common.loading")
	end
	local function unavailable(loc)
		return loc:Translate("common.unavailable")
	end
	local function read(getter)
		local ok, value = pcall(getter)
		if ok then
			return value
		end
		return nil
	end

	local profile = tab:CreateInfoPanel({ TitleKey = "dash.profile", Items = {
		{ LabelKey = "dash.userid", Value = player and tostring(player.UserId) or unavailable },
		{ LabelKey = "dash.country", Value = loading },
		{ LabelKey = "dash.language", Value = function()
			local locale = Localization.DetectLocale()
			local code = Localization.CodeFromLocale(locale)
			return code and (Localization.Names[code] .. " (" .. locale .. ")") or locale
		end },
		{ LabelKey = "dash.rank", Value = "…" },
	} })
	window.ProfilePanel = profile

	-- Country comes from Roblox's IP geolocation; it can fail, so it is optional.
	task.spawn(function()
		local code = read(function()
			return LocalizationService:GetCountryRegionForPlayerAsync(player)
		end)
		if not profile._dead then
			profile:SetItem("dash.country", (typeof(code) == "string" and code ~= "") and code or unavailable)
		end
	end)
	task.spawn(function()
		local rank = RankSystem.Resolve(player, Ranks)
		local style = RankSystem.Style(rank)
		badge:SetText(string.upper(rank))
		badge:Paint(style.Color, style.Filled)
		if not profile._dead then
			profile:SetItem("dash.rank", rank)
		end
		window.Rank = rank
	end)

	local age = read(function()
		return player.AccountAge
	end)
	local membership = read(function()
		return player.MembershipType
	end)
	local verified = read(function()
		return player.HasVerifiedBadge
	end)
	local function yesNo(value)
		return function(loc)
			return loc:Translate(value and "common.yes" or "common.no")
		end
	end
	tab:CreateInfoPanel({ TitleKey = "dash.account", Items = {
		{ LabelKey = "dash.age", Value = age and function(loc)
			return loc:Translate("dash.days", tostring(age))
		end or unavailable },
		{ LabelKey = "dash.premium", Value = membership and yesNo(membership == Enum.MembershipType.Premium) or unavailable },
		{ LabelKey = "dash.verified", Value = verified ~= nil and yesNo(verified) or unavailable },
		{ LabelKey = "dash.input", Value = function(loc)
			local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
			return loc:Translate(touch and "dash.touch" or "dash.keyboard")
		end },
	} })

	-- High LayoutOrder keeps this at the bottom, below anything developers add.
	tab:CreateParagraph({ Title = AboutMe.Title, Content = AboutMe.Content, LayoutOrder = 9000 })
end
end)

-- >>> src/Pages/MobileHUD.lua
define("Pages.MobileHUD", function(script, require)
return function(window, tab)
	local modes = {
		{ Value = "auto", LabelKey = "common.auto" },
		{ Value = "on", LabelKey = "common.on" },
		{ Value = "off", LabelKey = "common.off" },
	}
	window:Sync(tab:CreateDropdown({ NameKey = "mobile.mode", Options = modes, Callback = function(v)
		window:SetMobileMode(v)
	end }), function()
		return window.State.mobileMode
	end)
	window:Sync(tab:CreateToggle({ NameKey = "mobile.compact", Callback = function(v)
		window:SetCompact(v)
	end }), function()
		return window.State.compact
	end)
	window:Sync(tab:CreateSlider({ NameKey = "app.scale", Min = 60, Max = 140, Increment = 5, Suffix = "%", ReleaseOnly = true, Callback = function(v)
		window:SetUIScale(v / 100)
	end }), function()
		return window.State.uiScale * 100
	end)
	window:Sync(tab:CreateToggle({ NameKey = "mobile.floating", Callback = function(v)
		window:SetFloatingButton(v)
	end }), function()
		return window.State.floatingButton
	end)
	window:Sync(tab:CreateSlider({ NameKey = "mobile.size", Min = 36, Max = 72, Increment = 2, Suffix = "px", Callback = function(v)
		window:SetFloatingSize(v)
	end }), function()
		return window.State.floatingSize
	end)
	tab:CreateButton({ NameKey = "mobile.resetPos", Callback = function()
		window:ResetFloatingPosition()
	end })
	tab:CreateButton({ NameKey = "mobile.hide", Callback = function()
		window:Close()
	end })
	tab:CreateLabel({ TextKey = "mobile.hint" })
end
end)

-- >>> src/Pages/NotificationCenter.lua
define("Pages.NotificationCenter", function(script, require)
local Notifications = require(script.Parent.Parent.Core.Notifications)

return function(window, tab)
	local loc = window.ctx.loc
	local center = window.Notifications

	local types, positions = {}, {}
	for _, kind in ipairs(Notifications.Types) do
		table.insert(types, { Value = kind, LabelKey = "type." .. kind })
	end
	for _, position in ipairs(Notifications.Positions) do
		table.insert(positions, { Value = position, LabelKey = "pos." .. position })
	end

	local kind = tab:CreateDropdown({ NameKey = "notif.type", Options = types, Default = "Info" })
	local title = tab:CreateTextbox({ NameKey = "notif.title" })
	local body = tab:CreateTextbox({ NameKey = "notif.description" })
	local duration = tab:CreateSlider({ NameKey = "notif.duration", Min = 0, Max = 15, Default = 4, Suffix = "s" })
	local position = window:Sync(tab:CreateDropdown({ NameKey = "notif.position", Options = positions, Callback = function(v)
		center:SetPreference("position", v)
		window:_changed()
	end }), function()
		return center.Prefs.position
	end)
	local color = tab:CreateColorPicker({ NameKey = "notif.color", Default = Color3.fromHex("FF8C32") })

	tab:CreateButton({ NameKey = "common.send", Callback = function()
		local chosen = kind:Get() or "Info"
		window:Notify({
			Type = chosen,
			Title = title.Box.Text ~= "" and title.Box.Text or loc:Translate("notif.test"),
			Description = body.Box.Text ~= "" and body.Box.Text or loc:Translate("notif.testBody"),
			Duration = duration:Get(),
			Position = position:Get(),
			Color = chosen == "Custom" and color:Get() or nil,
		})
	end })

	local history = tab:CreateParagraph({ TitleKey = "notif.history", Content = "" })
	local function render()
		local lines = {}
		for i = 1, math.min(8, #center.History) do
			local entry = center.History[i]
			local line = "[" .. loc:Translate("type." .. entry.Type) .. "] " .. entry.Title
			if entry.Description ~= "" then
				line = line .. ": " .. entry.Description
			end
			table.insert(lines, line)
		end
		history:Set(#lines > 0 and table.concat(lines, "\n") or loc:Translate("notif.empty"))
	end
	center.Changed:Connect(render)
	loc.Changed:Connect(render)
	render()
	tab:CreateButton({ NameKey = "notif.clear", Callback = function()
		center:Clear()
	end })
end
end)

-- >>> src/Pages/Settings.lua
define("Pages.Settings", function(script, require)
local Root = script.Parent.Parent
local Localization = require(Root.Core.Localization)
local Notifications = require(Root.Core.Notifications)

return function(window, tab)
	local ctx = window.ctx
	local anim, theme, loc = ctx.anim, ctx.theme, ctx.loc
	local center = window.Notifications

	local general = tab:CreateSection({ NameKey = "set.general" })
	window:Sync(general:CreateToggle({ NameKey = "anim.enable", Callback = function(v)
		anim:SetEnabled(v)
		window:_changed()
	end }), function()
		return anim.Enabled
	end)
	window:Sync(general:CreateSlider({ NameKey = "app.scale", Min = 60, Max = 140, Increment = 5, Suffix = "%", ReleaseOnly = true, Callback = function(v)
		window:SetUIScale(v / 100)
	end }), function()
		return window.State.uiScale * 100
	end)
	local defaultTheme = general:CreateDropdown({ NameKey = "set.defaultTheme", Options = theme:List(), Default = theme.Name, Callback = function(name)
		window:SetDefaultTheme(name)
	end })
	local listed = table.concat(theme:List(), "\n")
	theme.Changed:Connect(function()
		local now = table.concat(theme:List(), "\n")
		if now ~= listed then
			listed = now
			defaultTheme:Refresh(theme:List())
		end
	end)

	local languages = { { Value = "auto", LabelKey = "common.auto" } }
	for _, code in ipairs(Localization.Languages) do
		table.insert(languages, { Value = code, Label = Localization.Names[code] })
	end
	window:Sync(general:CreateDropdown({ NameKey = "set.language", Options = languages, Callback = function(code)
		window:SetLanguage(code)
	end }), function()
		return loc.Preference
	end)
	window:Sync(general:CreateKeybind({ NameKey = "set.toggleKey", ChangedCallback = function(key)
		window:SetToggleKey(key)
		window:_changed()
	end }), function()
		return Enum.KeyCode[window.State.toggleKey]
	end)
	general:CreateButton({ NameKey = "set.reopen", Callback = function()
		window:Close()
		task.delay(0.8, function()
			window:Open()
		end)
	end })
	general:CreateButton({ NameKey = "set.reset", Callback = function()
		window:Confirm({ TitleKey = "set.reset", ContentKey = "set.resetAsk", Danger = true, OnConfirm = function()
			window:ResetInterface()
		end })
	end })

	local notices = tab:CreateSection({ NameKey = "set.notifications" })
	local positions = {}
	for _, position in ipairs(Notifications.Positions) do
		table.insert(positions, { Value = position, LabelKey = "pos." .. position })
	end
	window:Sync(notices:CreateToggle({ NameKey = "set.notifEnabled", Callback = function(v)
		center:SetPreference("enabled", v)
	end }), function()
		return center.Prefs.enabled
	end)
	window:Sync(notices:CreateDropdown({ NameKey = "notif.position", Options = positions, Callback = function(v)
		center:SetPreference("position", v)
		window:_changed()
	end }), function()
		return center.Prefs.position
	end)
	window:Sync(notices:CreateSlider({ NameKey = "notif.duration", Min = 0, Max = 15, Suffix = "s", Callback = function(v)
		center:SetPreference("duration", v)
	end }), function()
		return center.Prefs.duration
	end)

	local mobile = tab:CreateSection({ NameKey = "tab.mobile" })
	window:Sync(mobile:CreateDropdown({ NameKey = "mobile.mode", Options = {
		{ Value = "auto", LabelKey = "common.auto" }, { Value = "on", LabelKey = "common.on" }, { Value = "off", LabelKey = "common.off" },
	}, Callback = function(v)
		window:SetMobileMode(v)
	end }), function()
		return window.State.mobileMode
	end)

	local config = tab:CreateSection({ NameKey = "set.configs" })
	local autoLoad = config:CreateToggle({ NameKey = "config.autoLoad", Default = true, Callback = function(v)
		window:SetAutoLoad(v)
		window:_changed()
	end })
	window:Sync(autoLoad, function()
		return window.Store:GetAutoLoad()
	end)
	config:CreateButton({ NameKey = "set.openConfigs", Callback = function()
		window:SelectTab("Configuration Manager")
	end })

	window.StorageChanged:Connect(function()
		task.spawn(function()
			local preferred = window.Store:GetPreference("defaultTheme")
			defaultTheme:Refresh(theme:List())
			defaultTheme:Set(preferred or theme.Name, true)
			window:RefreshControls()
		end)
	end)
end
end)

-- >>> src/Pages/ThemeStudio.lua
define("Pages.ThemeStudio", function(script, require)
local Root = script.Parent.Parent
local Creator = require(Root.Core.Creator)
local UI = require(Root.Core.UI)
local Base = require(Root.Components.Base)

return function(window, tab)
	local ctx = window.ctx
	local theme, loc = ctx.theme, ctx.loc

	local picker = window:Sync(tab:CreateDropdown({ NameKey = "theme.theme", Options = theme:List(), Callback = function(name)
		window:SetTheme(name)
	end }), function()
		return theme.Name
	end)

	-- Live preview: bound to the same theme keys as the real interface.
	local preview = Base.create(ctx, tab, { NameKey = "theme.preview", DescriptionKey = "theme.previewText" }, { kind = "Preview" })
	local mock = Creator.new("Frame", { Name = "Mock", Size = UDim2.new(1, 0, 0, 86), LayoutOrder = 2, Parent = preview.Instance })
	theme:Bind(mock, { BackgroundColor3 = "Background", BackgroundTransparency = "WindowTransparency" })
	UI.corner(ctx, mock)
	UI.stroke(ctx, mock)
	local bar = Creator.new("Frame", { Size = UDim2.new(1, 0, 0, 24), Parent = mock })
	theme:Bind(bar, { BackgroundColor3 = "Surface", BackgroundTransparency = "BackgroundTransparency" })
	UI.corner(ctx, bar)
	local dot = Creator.new("Frame", { Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(8, 7), Parent = bar })
	theme:Bind(dot, { BackgroundColor3 = "Primary" })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
	local row = Creator.new("Frame", { Position = UDim2.fromOffset(8, 32), Size = UDim2.new(1, -16, 0, 46), Parent = mock })
	theme:Bind(row, { BackgroundColor3 = "Element", BackgroundTransparency = "ElementTransparency" })
	UI.corner(ctx, row)
	UI.stroke(ctx, row)
	UI.label(ctx, { Text = "NexoR", Position = UDim2.fromOffset(10, 6), Size = UDim2.new(0.5, 0, 0, 16), TextSize = 13, Parent = row }, "Text", "FontBold")
	UI.label(ctx, { Text = "Aa Bb Cc", Position = UDim2.fromOffset(10, 25), Size = UDim2.new(0.5, 0, 0, 14), TextSize = 11, Parent = row }, "SubText", "Font")
	UI.button(ctx, { Text = "Aa", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(56, 28), TextSize = 12, Parent = row }, "primary")
	local secondary = Creator.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -72, 0.5, 0), Size = UDim2.fromOffset(28, 28), Parent = row })
	theme:Bind(secondary, { BackgroundColor3 = "Secondary" })
	UI.corner(ctx, secondary)

	for _, entry in ipairs({
		{ "theme.primary", "Primary" }, { "theme.secondary", "Secondary" }, { "theme.background", "Background" },
		{ "theme.surface", "Surface" }, { "theme.panel", "Panel" }, { "theme.element", "Element" }, { "app.borderColor", "Border" },
	}) do
		local key = entry[2]
		window:Sync(tab:CreateColorPicker({ NameKey = entry[1], Callback = function(c)
			if key == "Primary" then
				window:SetPrimary(c)
			else
				window:SetThemeValue(key, c)
			end
		end }), function()
			return theme.Current[key]
		end)
	end
	window:Sync(tab:CreateSlider({ NameKey = "app.windowAlpha", Min = 0, Max = 90, Suffix = "%", Callback = function(v)
		window:SetThemeValue("WindowTransparency", v / 100)
	end }), function()
		return theme.Current.WindowTransparency * 100
	end)
	window:Sync(tab:CreateToggle({ NameKey = "app.borders", Callback = function(v)
		window:SetThemeValue("BordersVisible", v)
	end }), function()
		return theme.Current.BordersVisible
	end)
	window:Sync(tab:CreateSlider({ NameKey = "app.radius", Min = 0, Max = 20, Callback = function(v)
		window:SetThemeValue("CornerRadius", v)
	end }), function()
		return theme.Current.CornerRadius
	end)

	local nameBox = tab:CreateTextbox({ NameKey = "theme.name", MaxLength = 40 })
	local function notify(key, kind)
		window:Notify({ Title = loc:Translate(key), Type = kind })
	end
	tab:CreateButton({ NameKey = "theme.save", Callback = function()
		if window:SaveThemeAs(nameBox.Box.Text) then
			notify("theme.saved", "Success")
		else
			notify("theme.invalid", "Warning")
		end
	end })
	local delete = tab:CreateButton({ NameKey = "theme.delete", Callback = function()
		if window:DeleteTheme(theme.Name) then
			notify("theme.deleted", "Success")
		end
	end })
	tab:CreateButton({ NameKey = "theme.reset", Callback = function()
		theme:ClearOverrides()
		window:RefreshControls()
	end })

	local listed = table.concat(theme:List(), "\n")
	local function update()
		local now = table.concat(theme:List(), "\n")
		if now ~= listed then
			listed = now
			picker:Refresh(theme:List())
		end
		picker:Set(theme.Name, true)
		delete:SetLocked(theme.Custom[theme.Name] == nil)
	end
	theme.Changed:Connect(update)
	update()
end
end)

-- >>> src/Pages/UIComponents.lua
define("Pages.UIComponents", function(script, require)
-- Showcase: each demo's description is the call that creates it. Full docs: docs/Components.md
return function(window, tab)
	local loc = window.ctx.loc

	local interactive = tab:CreateSection({ NameKey = "comp.interactive" })
	local status = interactive:CreateLabel({ Text = "—" })
	local function report(name, value)
		status:Set(loc:Translate("comp.callback", name .. " = " .. tostring(value)))
	end
	local progress

	interactive:CreateButton({ Name = "Button", Description = "CreateButton({ Name, Description, ButtonText, Callback })", Callback = function()
		report("Button", "click")
	end })
	interactive:CreateToggle({ Name = "Toggle", Description = "CreateToggle({ Name, Default, Flag, Callback(bool) })", Callback = function(v)
		report("Toggle", v)
	end })
	interactive:CreateSlider({ Name = "Slider", Description = "CreateSlider({ Min, Max, Default, Increment, Suffix, Callback(n) })", Default = 40, Suffix = "%", Callback = function(v)
		report("Slider", v)
		if progress then
			progress:Set(v)
		end
	end })
	interactive:CreateDropdown({ Name = "Dropdown", Description = "CreateDropdown({ Options, Default, Callback(value) })", Options = { "Alpha", "Beta", "Gamma" }, Default = "Alpha", Callback = function(v)
		report("Dropdown", v)
	end })
	interactive:CreateMultiDropdown({ Name = "MultiDropdown", Description = "CreateMultiDropdown({ Options, Default, Max, Callback(list) })", Options = { "Red", "Green", "Blue" }, Default = { "Red" }, Callback = function(list)
		report("MultiDropdown", table.concat(list, ", "))
	end })
	interactive:CreateTextbox({ Name = "Textbox", Description = "CreateTextbox({ Placeholder, Numeric, MaxLength, Callback(text, enter) })", Placeholder = "NexoR", Callback = function(text)
		report("Textbox", text)
	end })
	interactive:CreateKeybind({ Name = "Keybind", Description = "CreateKeybind({ Default, Callback(key), ChangedCallback(key) })", Default = Enum.KeyCode.H, Callback = function(key)
		report("Keybind", key.Name)
	end })
	interactive:CreateColorPicker({ Name = "ColorPicker", Description = "CreateColorPicker({ Default, Callback(Color3) })", Default = Color3.fromHex("FF6A00"), Callback = function(color)
		report("ColorPicker", "#" .. color:ToHex())
	end })

	local info = tab:CreateSection({ NameKey = "comp.info" })
	info:CreateLabel({ Text = "Label: CreateLabel({ Text }) then :Set(text)" })
	info:CreateParagraph({ Title = "Paragraph", Content = "CreateParagraph({ Title, Content, Code })" })
	info:CreateSeparator({ Text = "Separator: CreateSeparator({ Text })" })
	info:CreateBadge({ Name = "Badge", Description = "CreateBadge({ Text, Color, Style })", Text = "NEW" })
	info:CreateInfoPanel({ Title = "InfoPanel", Items = { { "Library", "NexoR" }, { "Version", window.Library.Version } } })
	progress = info:CreateProgressBar({ Name = "ProgressBar", Description = "CreateProgressBar({ Value, Max }) then :Set(n)", Value = 40 })
	info:CreateLoader({ Name = "Loader", Description = "CreateLoader({ Speed, Color }) then :Start() / :Stop()" })
	local nested = info:CreateSection({ Name = "Section", Collapsible = true })
	nested:CreateLabel({ Text = "CreateSection({ Name, Collapsible }) returns a container." })

	local advanced = tab:CreateSection({ NameKey = "comp.advanced" })
	advanced:CreateButton({ Name = "Dialog", Description = "window:Dialog({ Title, Content, Buttons })", Callback = function()
		window:Dialog({ Title = "Dialog", Content = "A modal dialog with custom buttons.", Buttons = {
			{ NameKey = "common.close" },
			{ Name = "OK", Style = "primary", Callback = function()
				report("Dialog", "OK")
			end },
		} })
	end })
	advanced:CreateButton({ Name = "Confirm", Description = "window:Confirm({ Title, Content, Danger, OnConfirm, OnCancel })", Callback = function()
		window:Confirm({ Title = "Confirm", Content = "Continue?", OnConfirm = function()
			report("Confirm", true)
		end, OnCancel = function()
			report("Confirm", false)
		end })
	end })
	advanced:CreateButton({ Name = "Popup", Description = "window:Popup({ Title, Content, Duration, Buttons })", Callback = function()
		window:Popup({ Title = "Popup", Content = "A non-blocking card that closes after 5 seconds.", Duration = 5 })
	end })
	advanced:CreateButton({ Name = "Tooltip", Description = "Any element: Tooltip = \"text\", or window:AttachTooltip(gui, text)", Tooltip = "NexoR tooltip" })
	advanced:CreateButton({ Name = "Notification", Description = "window:Notify({ Title, Description, Type, Duration, Position })", Callback = function()
		window:Notify({ Title = "NexoR", Description = loc:Translate("notif.testBody"), Type = "Success" })
	end })
	advanced:CreateSearch({ Name = "Search", Description = "CreateSearch({ Items, Limit, Callback(item) })", Items = { "Button", "Toggle", "Slider", "Dropdown", "Textbox", "Keybind", "ColorPicker", "Dialog", "Popup", "Radial Wheel Menu" }, Callback = function(item)
		report("Search", item)
	end })
	local radial = window:CreateRadialMenu({ Items = {
		{ NameKey = "tab.dashboard", Icon = "home", Callback = function()
			window:SelectTab("Dashboard")
		end },
		{ NameKey = "tab.settings", Icon = "gear", Callback = function()
			window:SelectTab("Settings")
		end },
		{ NameKey = "tab.themes", Icon = "palette", Callback = function()
			window:SelectTab("Theme Studio")
		end },
		{ NameKey = "common.close", Icon = "x", Callback = function()
			window:Close()
		end },
	} })
	window.DemoRadialMenu = radial
	advanced:CreateButton({ Name = "Radial Wheel Menu", Description = "window:CreateRadialMenu({ Items, Key, Radius })", Callback = function()
		radial:Open()
	end })
end
end)

-- >>> src/init.lua
define("", function(script, require)
--[[
	NexoR UI Library v1.0.0
	Developer and owner: Omartf14
	A client-side Roblox UI library (Luau), distributed as a single file through GitHub.
	Load it with loader/loader.lua; see README.md.
	NexoR — Designed by Omartf14.
]]
local Players = game:GetService("Players")

local Core = script.Core
local Components = script.Components
local Window = require(Core.Window)
local Themes = require(Core.Themes)
local Localization = require(Core.Localization)
local RankSystem = require(Core.RankSystem)
local Container = require(Components.Container)
local Ranks = require(script.Config.Ranks)

for _, name in ipairs({
	"Button", "Toggle", "Slider", "Dropdown", "MultiDropdown", "Textbox", "Keybind", "ColorPicker",
	"Label", "Paragraph", "Separator", "Badge", "InfoPanel", "ProgressBar", "Loader", "Section", "Search",
}) do
	Container.Register(name, require(Components[name]))
end

local NexoR = {
	Version = "1.0.0",
	Author = "Omartf14",
	Windows = {},
	Ranks = RankSystem.Ranks,
	Themes = Themes.Order,
	Languages = Localization.Languages,
}

-- config: Title, Author, Version, Theme, Language, Size (Vector2), ToggleKey, Blur, UIScale,
-- BuiltInPages (default true), ConfigKey, Storage (adapter), Parent
function NexoR:CreateWindow(config)
	local window = Window.new(self, config or {})
	table.insert(self.Windows, window)
	return window
end

function NexoR:RegisterTheme(name, definition)
	Themes.Register(name, definition)
end

function NexoR:AddTranslations(code, entries)
	Localization.AddTranslations(code, entries)
end

-- Future Discord verification: fn(player) -> boolean. Can only grant "Member".
function NexoR:SetVerificationProvider(fn)
	RankSystem.SetVerificationProvider(fn)
end

function NexoR:GetRank(player)
	return RankSystem.Resolve(player or Players.LocalPlayer, Ranks)
end

-- Notifies through the most recently created window.
function NexoR:Notify(options)
	local window = self.Windows[#self.Windows]
	return window and window:Notify(options)
end

function NexoR:Destroy()
	for _, window in ipairs(table.clone(self.Windows)) do
		window:Destroy()
	end
end

return NexoR
end)

return bundleRequire(root)
