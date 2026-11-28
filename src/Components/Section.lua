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
