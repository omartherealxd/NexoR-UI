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
