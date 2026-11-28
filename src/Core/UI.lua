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
