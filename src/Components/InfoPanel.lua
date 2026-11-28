-- NexoR | Components/InfoPanel | Origin: original NexoR component.
local Creator = require(script.Parent.Parent.Core.Creator)
local UI = require(script.Parent.Parent.Core.UI)
local Base = require(script.Parent.Base)

-- options: Title/TitleKey, Items = { { Label|LabelKey, Value } or { "Label", "Value" } }
-- Value may be a function(loc) returning a string; it re-runs when the language changes.
return function(ctx, container, options)
	local derived = table.clone(options)
	derived.Name = options.Title or options.Name
	derived.NameKey = options.TitleKey or options.NameKey
	local element = Base.create(ctx, container, derived, { kind = "InfoPanel" })
	local list = Creator.new("Frame", { Name = "Rows", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2, Parent = element.Instance })
	UI.list(list, 4)
	local rows = {}

	local function show(row, value)
		row.Value = value
		ctx.loc:BindFn(row.ValueLabel, function(loc)
			row.ValueLabel.Text = typeof(value) == "function" and tostring(value(loc)) or tostring(value)
		end)
	end
	local function add(item, index)
		local name = item.LabelKey or item.Label or item[1]
		local value = item.Value
		if value == nil then
			value = item[2]
		end
		local frame = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = index, Parent = list })
		local label = UI.label(ctx, { Size = UDim2.new(0.45, -6, 0, 18), TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Parent = frame }, "SubText", "Font")
		if item.LabelKey then
			ctx.loc:Bind(label, "Text", item.LabelKey)
		else
			label.Text = tostring(item.Label or item[1])
		end
		local valueLabel = UI.label(ctx, { Position = UDim2.fromScale(0.45, 0), Size = UDim2.new(0.55, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 13, TextWrapped = true, Parent = frame }, "Text", "FontMedium")
		local row = { Label = label, ValueLabel = valueLabel }
		rows[name] = row
		show(row, value == nil and "—" or value)
	end
	for index, item in ipairs(options.Items or {}) do
		add(item, index)
	end

	-- label: the Label or LabelKey used when creating the row.
	function element:SetItem(label, value)
		if rows[label] then
			show(rows[label], value)
			self.Changed:Fire(label, value)
		else
			local count = 0
			for _ in pairs(rows) do
				count = count + 1
			end
			add({ Label = label, Value = value }, count + 1)
		end
	end
	function element:Get(label)
		return rows[label] and rows[label].ValueLabel.Text
	end
	element.SearchExtra = function()
		local parts = {}
		for _, row in pairs(rows) do
			table.insert(parts, row.Label.Text .. " " .. row.ValueLabel.Text)
		end
		return table.concat(parts, " ")
	end
	return element
end
