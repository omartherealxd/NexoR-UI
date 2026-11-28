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
