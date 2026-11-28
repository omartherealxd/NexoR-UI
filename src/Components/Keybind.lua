-- NexoR | Components/Keybind | Origin: original NexoR component.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Base = require(script.Parent.Base)

local function toKeyCode(value)
	if typeof(value) == "EnumItem" then
		return value.EnumType == Enum.KeyCode and value or nil
	end
	if typeof(value) == "string" then
		local ok, item = pcall(function()
			return Enum.KeyCode[value]
		end)
		return ok and item or nil
	end
	return nil
end

-- options: Name, Default (KeyCode), Flag, Callback(key) on press, ChangedCallback(key) on rebind.
-- While listening: Escape cancels, Backspace clears the binding.
return function(ctx, container, options)
	local element = Base.create(ctx, container, options, { kind = "Keybind", controlWidth = 100 })
	local key = toKeyCode(options.Default) or Enum.KeyCode.Unknown
	local listening = false
	local button = Creator.new("TextButton", { Size = UDim2.new(1, 0, 0, 28), TextSize = 12, Parent = element.Control })
	ctx.theme:Bind(button, { BackgroundColor3 = "Panel", TextColor3 = "Text", Font = "FontMedium" })
	UI.corner(ctx, button)
	local stroke = UI.stroke(ctx, button, function(t)
		return listening and t.Primary or t.Border
	end)

	local function render()
		if listening then
			button.Text = "…"
		else
			button.Text = key == Enum.KeyCode.Unknown and "—" or key.Name
		end
		ctx.theme:Refresh(stroke)
	end
	render()

	function element:Set(value, silent)
		local new = toKeyCode(value)
		if not new then
			return
		end
		local changed = new ~= key
		key = new
		render()
		if changed and not silent then
			UI.safe(options.ChangedCallback, key)
			self.Changed:Fire(key)
		end
	end
	function element:Get()
		return key
	end
	button.Activated:Connect(function()
		if element.Locked or listening then
			return
		end
		listening = true
		render()
		ctx.input:Capture(function(code)
			listening = false
			if code == Enum.KeyCode.Backspace then
				element:Set(Enum.KeyCode.Unknown)
			elseif code ~= Enum.KeyCode.Escape then
				element:Set(code)
			end
			render()
		end)
	end)
	element.Maid:Give(ctx.input:BindKey(function()
		return key
	end, function()
		if not element.Locked then
			UI.safe(options.Callback, key)
		end
	end))
	element.SearchExtra = function()
		return button.Text
	end
	return element
end
