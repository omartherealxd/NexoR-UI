-- NexoR | Components/Search | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Base = require(script.Parent.Base)

-- options: Name, Items = {strings}, Placeholder, Limit (default 6), Callback(item)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Search" })
	local items = options.Items or {}
	local box = Creator.new("TextBox", { Size = UDim2.new(1, 0, 0, 30), TextSize = 13, PlaceholderText = options.Placeholder or "", LayoutOrder = 2, ClipsDescendants = true, Parent = element.Instance })
	ctx.theme:Bind(box, { BackgroundColor3 = "Panel", TextColor3 = "Text", PlaceholderColor3 = "SubText", Font = "Font" })
	UI.corner(ctx, box)
	UI.stroke(ctx, box)
	UI.padding(box, 0, 10)
	if not options.Placeholder then
		ctx.loc:Bind(box, "PlaceholderText", "common.search")
	end
	local results = Creator.new("Frame", { Name = "Results", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3, Parent = element.Instance })
	UI.list(results, 2)

	function element:Search(query)
		query = string.lower(tostring(query or ""))
		local matches = {}
		if query ~= "" then
			for _, item in ipairs(items) do
				if string.find(string.lower(tostring(item)), query, 1, true) then
					table.insert(matches, item)
					if #matches >= (options.Limit or 6) then
						break
					end
				end
			end
		end
		return matches
	end
	local chosen
	local function clear()
		for _, child in ipairs(results:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
	end
	local function render()
		clear()
		if chosen == box.Text then
			return
		end
		chosen = nil
		for index, item in ipairs(element:Search(box.Text)) do
			local row = Creator.new("TextButton", { Size = UDim2.new(1, 0, 0, 28), Text = "   " .. tostring(item), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = index, Parent = results })
			ctx.theme:Bind(row, { BackgroundColor3 = "Panel", TextColor3 = "Text", Font = "Font" })
			UI.corner(ctx, row)
			row.Activated:Connect(function()
				chosen = tostring(item)
				box.Text = chosen
				clear()
				element:_emit(item)
			end)
		end
	end
	box:GetPropertyChangedSignal("Text"):Connect(render)
	function element:SetItems(list)
		items = list or {}
		render()
	end
	function element:Set(text)
		box.Text = tostring(text or "")
	end
	function element:Get()
		return box.Text
	end
	element.Box = box
	return element
end
