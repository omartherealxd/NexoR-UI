-- NexoR | Components/Label | Origin: original NexoR component.
local Base = require(script.Parent.Base)

-- options: Text or TextKey, Color
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Text or options.Name or ""
	derived.NameKey = options.TextKey or options.NameKey
	derived.Description, derived.DescriptionKey = nil, nil
	local element = Base.create(ctx, container, derived, { kind = "Label", card = false })
	element.TitleLabel.Visible = true
	ctx.theme:Bind(element.TitleLabel, { TextColor3 = function(t)
		return options.Color or t.SubText
	end })
	function element:Set(text)
		self:SetTitle(text)
		self.TitleLabel.Visible = true
	end
	function element:Get()
		return self.TitleLabel.Text
	end
	return element
end
