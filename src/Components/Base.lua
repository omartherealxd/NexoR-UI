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
