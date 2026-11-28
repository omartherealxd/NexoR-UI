-- NexoR | Components/Textbox | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Base = require(script.Parent.Base)

-- options: Name, Default, Placeholder, ClearOnFocus, Numeric, MaxLength, Flag, Callback(text, enterPressed)
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Textbox", controlWidth = 150 })
	local box = Creator.new("TextBox", {
		Size = UDim2.new(1, 0, 0, 28), PlaceholderText = options.Placeholder or "",
		ClearTextOnFocus = options.ClearOnFocus == true, TextSize = 13, ClipsDescendants = true, Parent = element.Control,
	})
	ctx.theme:Bind(box, { BackgroundColor3 = "Panel", TextColor3 = "Text", PlaceholderColor3 = "SubText", Font = "Font" })
	UI.corner(ctx, box)
	UI.stroke(ctx, box)
	UI.padding(box, 0, 8)
	if options.PlaceholderKey then
		ctx.loc:Bind(box, "PlaceholderText", options.PlaceholderKey)
	end
	local value = ""

	local function clean(text)
		text = tostring(text)
		if options.Numeric and text ~= "" and not tonumber(text) then
			return nil
		end
		if options.MaxLength then
			local length = utf8.len(text)
			if length and length > options.MaxLength then
				text = string.sub(text, 1, utf8.offset(text, options.MaxLength + 1) - 1)
			end
		end
		return text
	end

	function element:Set(text, silent)
		if typeof(text) ~= "string" and typeof(text) ~= "number" then
			return
		end
		local cleaned = clean(text)
		if cleaned == nil then
			box.Text = value
			return
		end
		local changed = cleaned ~= value
		value = cleaned
		box.Text = value
		if changed and not silent then
			self:_emit(value, false)
		end
	end
	function element:Get()
		return value
	end
	box.FocusLost:Connect(function(enterPressed)
		local cleaned = not element.Locked and clean(box.Text) or nil
		if cleaned == nil then
			box.Text = value
			return
		end
		local changed = cleaned ~= value
		value = cleaned
		box.Text = value
		if changed or enterPressed then
			element:_emit(value, enterPressed == true)
		end
	end)
	element.OnLock = function(locked)
		box.TextEditable = not locked
	end
	element.Box = box
	element:Set(options.Default or "", true)
	return element
end
