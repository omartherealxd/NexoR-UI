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
