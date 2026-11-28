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
