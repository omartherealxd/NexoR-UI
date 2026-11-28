local Root = script.Parent.Parent
local Creator = require(Root.Core.Creator)
local UI = require(Root.Core.UI)
local Animations = require(Root.Core.Animations)
local Base = require(Root.Components.Base)

return function(window, tab)
	local ctx = window.ctx
	local anim = ctx.anim
	local selected = "WindowOpen"
	local function setting()
		return anim.Settings[selected]
	end

	window:Sync(tab:CreateToggle({ NameKey = "anim.enable", Callback = function(v)
		anim:SetEnabled(v)
		window:_changed()
	end }), function()
		return anim.Enabled
	end)
	window:Sync(tab:CreateSlider({ NameKey = "anim.intensity", Min = 0, Max = 200, Increment = 10, Suffix = "%", Callback = function(v)
		anim:SetIntensity(v / 100)
	end }), function()
		return anim.Intensity * 100
	end)
	tab:CreateDropdown({ NameKey = "anim.type", Options = Animations.Types, Default = selected, Callback = function(v)
		selected = v
		window:RefreshControls()
	end })
	window:Sync(tab:CreateSlider({ NameKey = "anim.duration", Min = 0, Max = 1.5, Increment = 0.01, Suffix = "s", Callback = function(v)
		anim:Set(selected, "Duration", v)
	end }), function()
		return setting().Duration
	end)
	window:Sync(tab:CreateDropdown({ NameKey = "anim.style", Options = Animations.Styles, Callback = function(v)
		anim:Set(selected, "Style", v)
	end }), function()
		return setting().Style
	end)
	window:Sync(tab:CreateDropdown({ NameKey = "anim.direction", Options = Animations.Directions, Callback = function(v)
		anim:Set(selected, "Direction", v)
	end }), function()
		return setting().Direction
	end)
	window:Sync(tab:CreateToggle({ NameKey = "anim.typeEnabled", Callback = function(v)
		anim:Set(selected, "Enabled", v)
	end }), function()
		return setting().Enabled
	end)

	local card = Base.create(ctx, tab, {}, { kind = "Preview" })
	local stage = Creator.new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = 1, Parent = card.Instance })
	local box = Creator.new("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(2, 3), Parent = stage })
	ctx.theme:Bind(box, { BackgroundColor3 = "Primary" })
	UI.corner(ctx, box)
	local scale = Creator.new("UIScale", { Parent = box })
	local forward = false
	tab:CreateButton({ NameKey = "common.preview", Callback = function()
		forward = not forward
		local target = forward and UDim2.new(1, -30, 0, 3) or UDim2.fromOffset(2, 3)
		scale.Scale = 1 - anim:Offset(0.4, selected)
		anim:Play(selected, box, { Position = target })
		anim:Play(selected, scale, { Scale = 1 })
	end })
	tab:CreateButton({ NameKey = "anim.reset", Callback = function()
		anim:Reset()
		window:RefreshControls()
	end })
end
