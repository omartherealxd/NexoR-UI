-- NexoR | Components/Tooltip | Origin: original NexoR module. Hover on PC, long press on touch.
local Creator = require(script.Parent.Parent.Core.Creator)
local UI = require(script.Parent.Parent.Core.UI)

local Tooltip = {}

local function surface(ctx)
	if ctx.tooltip and ctx.tooltip.Parent then
		return ctx.tooltip
	end
	local label = Creator.new("TextLabel", {
		Name = "Tooltip", Visible = false, AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0), TextSize = 12, BackgroundTransparency = 0, ZIndex = 50, Parent = ctx.overlay,
	})
	ctx.theme:Bind(label, { BackgroundColor3 = "Panel", TextColor3 = "Text", Font = "Font" })
	UI.padding(label, 6, 8)
	UI.corner(ctx, label)
	UI.stroke(ctx, label)
	ctx.tooltip = label
	return label
end

-- text: string or function returning a string ("" shows nothing).
function Tooltip.Attach(ctx, target, text)
	local token = 0
	local function hide()
		token = token + 1
		if ctx.tooltip and ctx.tooltipOwner == target then
			ctx.tooltip.Visible = false
		end
	end
	local function show(wait)
		token = token + 1
		local mine = token
		task.delay(wait, function()
			if mine ~= token or not target.Parent or ctx.window.Destroyed then
				return
			end
			local value = typeof(text) == "function" and text() or tostring(text)
			if value == "" then
				return
			end
			local label = surface(ctx)
			local position, size = target.AbsolutePosition, target.AbsoluteSize
			local y = position.Y + size.Y + 4
			if y + 30 > ctx.overlay.AbsoluteSize.Y then
				y = position.Y - 30
			end
			label.Text = value
			label.Position = UDim2.fromOffset(position.X + 8, y)
			label.Visible = true
			ctx.tooltipOwner = target
		end)
	end
	target.MouseEnter:Connect(function()
		show(0.4)
	end)
	target.MouseLeave:Connect(hide)
	target.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			show(0.5)
		end
	end)
	target.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			hide()
		end
	end)
	target.Destroying:Connect(hide)
end

return Tooltip
