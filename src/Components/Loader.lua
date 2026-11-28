-- NexoR | Components/Loader | Origin: original NexoR component.
local TweenService = game:GetService("TweenService")
local Creator = require(script.Parent.Parent.Core.Creator)
local Base = require(script.Parent.Base)

-- options: Name, Speed (turns per second), Color, Running (default true)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Loader", controlWidth = 28 })
	local ring = Creator.new("Frame", { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(4, 4), Parent = element.Control })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
	local stroke = Creator.new("UIStroke", { Thickness = 3, Parent = ring })
	ctx.theme:Bind(stroke, { Color = function(t)
		return options.Color or t.Primary
	end })
	local gradient = Creator.new("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Parent = stroke,
	})
	local duration = 1 / math.clamp(tonumber(options.Speed) or 1, 0.1, 5)
	local spin = TweenService:Create(gradient, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
	element.Running = false
	function element:Start()
		if not self.Running then
			self.Running = true
			ring.Visible = true
			gradient.Rotation = 0
			spin:Play()
		end
	end
	function element:Stop()
		self.Running = false
		spin:Cancel()
		ring.Visible = false
	end
	element.Maid:Give(function()
		spin:Cancel()
	end)
	if options.Running == false then
		ring.Visible = false
	else
		element:Start()
	end
	return element
end
