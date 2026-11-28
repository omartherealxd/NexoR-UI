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
