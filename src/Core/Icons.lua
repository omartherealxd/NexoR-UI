-- NexoR | Core/Icons | Origin: original NexoR module. Icons are drawn with frames (no asset ids).
local Creator = require(script.Parent.Creator)

local Icons = {}

-- Shapes on a 16x16 grid: { x, y, w, h, corner(0..0.5), rotation, outline }
local SHAPES = {
	home = { { 7, 2, 2, 2 }, { 5, 4, 6, 2 }, { 3, 6, 10, 2 }, { 4, 8, 8, 7, 0.1, 0, true }, { 7, 11, 2, 4 } },
	grid = { { 1.5, 1.5, 5, 5, 0.2, 0, true }, { 9.5, 1.5, 5, 5, 0.2 }, { 1.5, 9.5, 5, 5, 0.2, 0, true }, { 9.5, 9.5, 5, 5, 0.2, 0, true } },
	sliders = { { 1, 3, 14, 1.4 }, { 1, 7.3, 14, 1.4 }, { 1, 11.6, 14, 1.4 }, { 9, 1.7, 4, 4, 0.5 }, { 3, 6, 4, 4, 0.5 }, { 8, 10.3, 4, 4, 0.5 } },
	palette = { { 1.5, 1.5, 13, 13, 0.5, 0, true }, { 4, 4, 3, 3, 0.5 }, { 9, 4, 3, 3, 0.5 }, { 9, 9, 3, 3, 0.5 } },
	motion = { { 1, 4, 5, 1.4, 0.5 }, { 0, 7.3, 5, 1.4, 0.5 }, { 2, 10.6, 4, 1.4, 0.5 }, { 7.5, 4, 8, 8, 0.5 } },
	phone = { { 4, 1, 8, 14, 0.2, 0, true }, { 6.5, 11.8, 3, 1.4, 0.5 } },
	save = { { 2, 2, 12, 12, 0.15, 0, true }, { 5, 2, 6, 4 }, { 4.5, 8.5, 7, 5.5, 0.1, 0, true } },
	bell = { { 4, 3, 8, 9, 0.45 }, { 2, 10.5, 12, 1.8, 0.5 }, { 6.5, 12.8, 3, 2.6, 0.5 }, { 7.1, 1, 1.8, 3, 0.5 } },
	gear = { { 4, 4, 8, 8, 0.5, 0, true }, { 7, 0.5, 2, 3 }, { 7, 12.5, 2, 3 }, { 0.5, 7, 3, 2 }, { 12.5, 7, 3, 2 }, { 2.4, 2.4, 2.4, 2.4, 0.3 }, { 11.2, 2.4, 2.4, 2.4, 0.3 }, { 2.4, 11.2, 2.4, 2.4, 0.3 }, { 11.2, 11.2, 2.4, 2.4, 0.3 } },
	info = { { 1.5, 1.5, 13, 13, 0.5, 0, true }, { 7, 4.2, 2, 2, 0.5 }, { 7, 7.2, 2, 5, 0.3 } },
	search = { { 2, 2, 9, 9, 0.5, 0, true }, { 9.6, 9.6, 2.6, 2.6, 0.5 }, { 11.4, 11.4, 2.8, 2.8, 0.5 } },
	x = { { 2, 7.2, 12, 1.6, 0.5, 45 }, { 2, 7.2, 12, 1.6, 0.5, -45 } },
	minus = { { 2, 7.2, 12, 1.6, 0.5 } },
	check = { { 1.6, 8.6, 6, 1.8, 0.5, 45 }, { 4.8, 7, 10.6, 1.8, 0.5, -50 } },
	chevron = { { 3, 5, 10, 2 }, { 5, 7, 6, 2 }, { 7, 9, 2, 2 } },
	chevronUp = { { 7, 5, 2, 2 }, { 5, 7, 6, 2 }, { 3, 9, 10, 2 } },
	chevronRight = { { 5, 3, 2, 10 }, { 7, 5, 2, 6 }, { 9, 7, 2, 2 } },
	dot = { { 4.5, 4.5, 7, 7, 0.5 } },
	star = { { 7, 2, 2, 12, 0.5 }, { 2, 7, 12, 2, 0.5 }, { 5, 5, 6, 6, 0.5 } },
}

local function rotated(shapes)
	for _, shape in ipairs(shapes) do
		if shape[6] and shape[6] ~= 0 then
			return true
		end
	end
	return false
end

function Icons.Has(name)
	return SHAPES[name] ~= nil
end

-- color: theme key string or function(theme). Strings starting with rbx are used as images.
function Icons.Create(ctx, name, size, color, parent)
	local theme = ctx.theme
	local isImage = typeof(name) == "string" and name:sub(1, 3) == "rbx"
	local shapes = not isImage and (SHAPES[name] or SHAPES.star)
	-- Roblox does not clip rotated objects in scroll areas, but it does clip a CanvasGroup.
	local class = (shapes and rotated(shapes)) and "CanvasGroup" or "Frame"
	local holder = Creator.new(class, { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), Parent = parent })
	local parts = {}
	if isImage then
		local image = Creator.new("ImageLabel", { Size = UDim2.fromScale(1, 1), Image = name, ScaleType = Enum.ScaleType.Fit, Parent = holder })
		theme:Bind(image, { ImageColor3 = color })
		parts[1] = image
		return holder, parts
	end
	for _, s in ipairs(shapes) do
		local part = Creator.new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((s[1] + s[3] / 2) / 16, (s[2] + s[4] / 2) / 16),
			Size = UDim2.fromScale(s[3] / 16, s[4] / 16),
			Rotation = s[6] or 0,
			Parent = holder,
		})
		Creator.new("UICorner", { CornerRadius = UDim.new(s[5] or 0, 0), Parent = part })
		if s[7] then
			part.BackgroundTransparency = 1
			local stroke = Creator.new("UIStroke", { Thickness = 1.4, Parent = part })
			theme:Bind(stroke, { Color = color })
			table.insert(parts, stroke)
		else
			theme:Bind(part, { BackgroundColor3 = color })
			table.insert(parts, part)
		end
	end
	return holder, parts
end

function Icons.Refresh(ctx, parts)
	for _, part in ipairs(parts) do
		ctx.theme:Refresh(part)
	end
end

return Icons
