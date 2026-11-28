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
