-- NexoR | Components/Paragraph | Origin: original NexoR component.
local Base = require(script.Parent.Base)

-- options: Title/TitleKey, Content/ContentKey, Code (monospace)
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Title or options.Name or ""
	derived.NameKey = options.TitleKey or options.NameKey
	derived.Description = options.Content or ""
	derived.DescriptionKey = options.ContentKey
	local element = Base.create(ctx, container, derived, { kind = "Paragraph" })
	element.TitleLabel.Visible = derived.Name ~= "" or derived.NameKey ~= nil
	if options.Code then
		ctx.theme:Bind(element.DescriptionLabel, { Font = function()
			return Enum.Font.Code
		end })
	end
	function element:Set(content)
		self:SetDescription(content)
	end
	function element:Get()
		return self.DescriptionLabel.Text
	end
	return element
end
