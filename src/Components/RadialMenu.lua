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
