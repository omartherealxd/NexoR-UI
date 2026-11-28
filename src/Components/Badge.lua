-- NexoR | Components/Badge | Origin: original NexoR component.
local Base = require(script.Parent.Base)

-- options: Name, Text, Color (Color3), Style = "filled" | "outline"
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Name or ""
	local element = Base.create(ctx, container, derived, { kind = "Badge", controlWidth = 110 })
	local pill = Base.pill(ctx, element.Control, options.Text or "NEW", options.Color, options.Style ~= "outline")
	pill.Instance.AnchorPoint = Vector2.new(1, 0.5)
	pill.Instance.Position = UDim2.new(1, 0, 0.5, 0)
	function element:Set(text)
		pill:SetText(text)
	end
	function element:Get()
		return pill.Instance.Text
	end
	function element:SetColor(color, filled)
		pill:Paint(color, filled)
	end
	element.SearchExtra = function()
		return pill.Instance.Text
	end
	return element
end
