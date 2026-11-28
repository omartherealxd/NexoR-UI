local Root = script.Parent.Parent
local Creator = require(Root.Core.Creator)
local UI = require(Root.Core.UI)
local Base = require(Root.Components.Base)

return function(window, tab)
	local ctx = window.ctx
	local brand = Base.create(ctx, tab, {}, { kind = "Brand" })
	local row = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 64), LayoutOrder = 1, Parent = brand.Instance })
	window:BrandMark(row, 64)
	UI.label(ctx, { Text = "NexoR", Position = UDim2.fromOffset(78, 10), Size = UDim2.new(1, -78, 0, 26), TextSize = 24, Parent = row }, "Text", "FontBold")
	UI.label(ctx, { Text = "Designed by Omartf14.", Position = UDim2.fromOffset(78, 38), Size = UDim2.new(1, -78, 0, 16), TextSize = 13, Parent = row }, "Light", "FontMedium")
	brand.SearchExtra = function()
		return "nexor omartf14"
	end

	tab:CreateInfoPanel({ Items = {
		{ LabelKey = "about.version", Value = window.Library.Version },
		{ LabelKey = "about.developer", Value = "Omartf14" },
		{ LabelKey = "about.owner", Value = "Omartf14" },
	} })
	tab:CreateParagraph({ ContentKey = "about.description" })
	tab:CreateParagraph({ TitleKey = "about.credits", Content = "Architecture reference: WindUI v1.6.66 by Footagesus (MIT), github.com/Footagesus/WindUI. NexoR's code is original; no WindUI code is included." })
	tab:CreateParagraph({ TitleKey = "about.license", Content = "© 2026 Omartf14. All rights reserved. See LICENSE and THIRD_PARTY_NOTICES.md." })
	tab:CreateParagraph({ TitleKey = "about.docs", ContentKey = "about.docsText" })
	tab:CreateLabel({ Text = "NexoR — Designed by Omartf14." })
end
