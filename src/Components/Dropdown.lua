-- NexoR | Components/Dropdown | Origin: original NexoR component (also powers MultiDropdown).
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)
local Base = require(script.Parent.Base)

local ROW = 30

-- option: string/number, or { Value, Label, LabelKey }
local function normalize(list)
	local items = {}
	for _, option in ipairs(list or {}) do
		if typeof(option) == "table" then
			table.insert(items, { Value = option.Value, Label = option.Label or tostring(option.Value), LabelKey = option.LabelKey })
		else
			table.insert(items, { Value = option, Label = tostring(option) })
		end
	end
	return items
end

-- options: Name, Options, Default, Max (multi), Flag, Callback(value | {values})
return function(ctx, container, options, multi)
	local items = normalize(options.Options)
	local element = Base.create(ctx, container, options, { kind = multi and "MultiDropdown" or "Dropdown", controlWidth = 150 })
	local selected, rows, open = {}, {}, false

	local selector = Creator.new("TextButton", { Name = "Selector", Size = UDim2.new(1, 0, 0, 28), Parent = element.Control })
	ctx.theme:Bind(selector, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, selector)
	UI.stroke(ctx, selector)
	local current = UI.label(ctx, { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -28, 1, 0), TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, Parent = selector }, "Text", "Font")
	local arrowDown = Icons.Create(ctx, "chevron", 10, "SubText", selector)
	local arrowUp = Icons.Create(ctx, "chevronUp", 10, "SubText", selector)
	arrowDown.Position = UDim2.new(1, -18, 0.5, -5)
	arrowUp.Position = arrowDown.Position
	arrowUp.Visible = false

	local holder = Creator.new("Frame", { Name = "List", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), ClipsDescendants = true, Visible = false, LayoutOrder = 2, Parent = element.Instance })
	local scroller = Creator.new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), Parent = holder })
	ctx.theme:Bind(scroller, { ScrollBarImageColor3 = "Border" })
	UI.list(scroller, 2)

	local function labelOf(item)
		return item.LabelKey and ctx.loc:Translate(item.LabelKey) or item.Label
	end
	local function find(value)
		for _, item in ipairs(items) do
			if item.Value == value then
				return item
			end
		end
		return nil
	end
	local function values()
		local out = {}
		for _, item in ipairs(items) do
			if selected[item.Value] then
				table.insert(out, item.Value)
			end
		end
		return out
	end
	local function paint()
		local names = {}
		for _, item in ipairs(items) do
			if selected[item.Value] then
				table.insert(names, labelOf(item))
			end
		end
		current.Text = #names > 0 and table.concat(names, ", ") or "—"
		for value, row in pairs(rows) do
			ctx.theme:Refresh(row.Button)
			row.Check.Visible = selected[value] == true
		end
	end
	local function height()
		return math.min(#items, 5) * (ROW + 2)
	end
	local function setOpen(state)
		open = state and not element.Locked
		arrowDown.Visible, arrowUp.Visible = not open, open
		if open then
			holder.Visible = true
			ctx.anim:Play("DropdownOpen", holder, { Size = UDim2.new(1, 0, 0, height()) })
		else
			ctx.anim:Play("DropdownOpen", holder, { Size = UDim2.new(1, 0, 0, 0) }, function()
				if not open then
					holder.Visible = false
				end
			end)
		end
	end
	local function choose(value)
		if element.Locked then
			return
		end
		if multi then
			if selected[value] then
				selected[value] = nil
			elseif not options.Max or #values() < options.Max then
				selected[value] = true
			else
				return
			end
			paint()
			element:_emit(values())
		else
			local changed = not selected[value]
			selected = { [value] = true }
			paint()
			setOpen(false)
			if changed then
				element:_emit(value)
			end
		end
	end
	local function build()
		for _, row in pairs(rows) do
			row.Button:Destroy()
		end
		rows = {}
		for index, item in ipairs(items) do
			local button = Creator.new("TextButton", { Name = "Option", Size = UDim2.new(1, -4, 0, ROW), LayoutOrder = index, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = scroller })
			UI.corner(ctx, button)
			ctx.theme:Bind(button, {
				BackgroundColor3 = function(t)
					return selected[item.Value] and t.ElementHover or t.Panel
				end,
				TextColor3 = function(t)
					return selected[item.Value] and t.Primary or t.Text
				end,
				Font = "Font",
			})
			ctx.loc:BindFn(button, function()
				button.Text = "   " .. labelOf(item)
			end)
			local check = Icons.Create(ctx, "dot", 12, "Primary", button)
			check.Position = UDim2.new(1, -20, 0.5, -6)
			button.Activated:Connect(function()
				choose(item.Value)
			end)
			rows[item.Value] = { Button = button, Check = check }
		end
		paint()
	end

	function element:Set(value, silent)
		local new = {}
		if multi then
			if value ~= nil and typeof(value) ~= "table" then
				return
			end
			if value then
				for _, v in ipairs(value) do
					if find(v) then
						new[v] = true
					end
				end
			end
		elseif value ~= nil then
			if not find(value) then
				return
			end
			new[value] = true
		end
		local same = true
		for key in pairs(new) do
			same = same and selected[key] == true
		end
		for key in pairs(selected) do
			same = same and new[key] == true
		end
		if same then
			return
		end
		selected = new
		paint()
		if not silent then
			self:_emit(self:Get())
		end
	end
	function element:Get()
		if multi then
			return values()
		end
		return values()[1]
	end
	function element:Refresh(newOptions)
		items = normalize(newOptions)
		for value in pairs(selected) do
			if not find(value) then
				selected[value] = nil
			end
		end
		build()
		if open then
			holder.Size = UDim2.new(1, 0, 0, height())
		end
	end
	function element:Open()
		setOpen(true)
	end
	function element:Close()
		setOpen(false)
	end
	element.OnLock = function(locked)
		if locked then
			setOpen(false)
		end
	end
	element.SearchExtra = function()
		return current.Text
	end
	selector.Activated:Connect(function()
		setOpen(not open)
	end)
	build()
	ctx.loc:BindFn(current, paint)
	if options.Default ~= nil then
		element:Set(options.Default, true)
	end
	return element
end
