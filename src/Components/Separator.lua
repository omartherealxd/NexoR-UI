-- NexoR | Components/Separator | Origin: original NexoR component.
local Creator = require(script.Parent.Parent.Core.Creator)
local Base = require(script.Parent.Base)

-- options: Text or TextKey (optional)
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Text or options.Name
	derived.NameKey = options.TextKey or options.NameKey
	local element = Base.create(ctx, container, derived, { kind = "Separator", card = false })
	if element.TitleLabel then
		element.TitleLabel.TextSize = 12
		ctx.theme:Bind(element.TitleLabel, { TextColor3 = "SubText" })
	end
	local line = Creator.new("Frame", { Name = "Line", Size = UDim2.new(1, 0, 0, 1), LayoutOrder = 2, Parent = element.Instance })
	ctx.theme:Bind(line, { BackgroundColor3 = "Border" })
	return element
end
