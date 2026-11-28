-- NexoR | Core/Creator | Origin: pattern adapted from WindUI's Creator.New and per-class defaults (re-implemented).
local Creator = {}

local DEFAULTS = {
	Frame = { BorderSizePixel = 0 },
	CanvasGroup = { BorderSizePixel = 0 },
	ScrollingFrame = {
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	},
	TextLabel = { BorderSizePixel = 0, BackgroundTransparency = 1, Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left },
	TextButton = { BorderSizePixel = 0, AutoButtonColor = false, Text = "", TextSize = 14 },
	TextBox = { BorderSizePixel = 0, ClearTextOnFocus = false, Text = "", TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left },
	ImageLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
	UIListLayout = { SortOrder = Enum.SortOrder.LayoutOrder },
	UIStroke = { ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
	ScreenGui = { ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling },
}

function Creator.new(className, props, children)
	local instance = Instance.new(className)
	for key, value in pairs(DEFAULTS[className] or {}) do
		instance[key] = value
	end
	local parent
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			instance[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = instance
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

return Creator
