-- NexoR | Components/Button | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)
local Base = require(script.Parent.Base)

-- options: Name, Description, ButtonText, Callback()
return function(ctx, container, options)
	local pillText = options.ButtonText or options.ButtonTextKey
	local element = Base.create(ctx, container, options, { kind = "Button", class = "TextButton", controlWidth = pillText and 80 or 20 })
	local frame = element.Instance
	local pill
	if pillText then
		pill = Creator.new("TextLabel", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 0, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Parent = element.Control })
		ctx.theme:Bind(pill, { BackgroundColor3 = "Primary", TextColor3 = "OnPrimary", Font = "FontBold" })
		UI.corner(ctx, pill)
		if options.ButtonTextKey then
			ctx.loc:Bind(pill, "Text", options.ButtonTextKey)
		else
			pill.Text = options.ButtonText
		end
	else
		local icon = Icons.Create(ctx, "chevronRight", 12, "Primary", element.Control)
		icon.Position = UDim2.fromOffset(4, 8)
	end
	UI.hover(ctx, frame, 0.35)
	frame.MouseEnter:Connect(function()
		ctx.anim:Play("ButtonHover", frame, { BackgroundColor3 = ctx.theme.Current.ElementHover })
		if pill then
			ctx.anim:Play("ButtonHover", pill, { BackgroundColor3 = ctx.theme.Current.Secondary })
		end
	end)
	frame.MouseLeave:Connect(function()
		ctx.anim:Play("ButtonHover", frame, { BackgroundColor3 = ctx.theme.Current.Element })
		if pill then
			ctx.anim:Play("ButtonHover", pill, { BackgroundColor3 = ctx.theme.Current.Primary })
		end
	end)
	function element:Fire()
		if self.Locked then
			return false
		end
		self:_emit()
		return true
	end
	frame.Activated:Connect(function()
		element:Fire()
	end)
	return element
end
