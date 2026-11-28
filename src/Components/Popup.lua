-- NexoR | Components/Popup | Origin: original NexoR component. Non-blocking floating card.
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)
local Icons = require(Core.Icons)
local Dialog = require(script.Parent.Dialog)

local Popup = {}

-- options: Title, Content, Duration (seconds, optional), Buttons
function Popup.Open(ctx, options)
	local anim = ctx.anim
	local card = Creator.new("Frame", { Name = "Popup", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 56), Size = UDim2.fromOffset(280, 0), AutomaticSize = Enum.AutomaticSize.Y, Active = true, ZIndex = 10, Parent = ctx.overlay })
	ctx.theme:Bind(card, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, card)
	local stroke = UI.stroke(ctx, card, "Primary")
	UI.padding(card, 14)
	UI.list(card, 8)
	local scale = Creator.new("UIScale", { Parent = card })
	local handle = { Instance = card, Buttons = {}, Closed = false, Stroke = stroke }
	function handle.Close()
		if handle.Closed then
			return
		end
		handle.Closed = true
		anim:Play("Popup", scale, { Scale = 1 - anim:Offset(0.1, "Popup") }, function()
			card:Destroy()
		end)
	end
	local top = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1, Parent = card })
	local title = UI.label(ctx, { Size = UDim2.new(1, -28, 1, 0), TextSize = 15, TextTruncate = Enum.TextTruncate.AtEnd, Parent = top }, "Text", "FontBold")
	title.Text = tostring(options.Title or "")
	local close = Creator.new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromOffset(24, 22), Position = UDim2.new(1, -24, 0, 0), Parent = top })
	local x = Icons.Create(ctx, "x", 10, "SubText", close)
	x.Position = UDim2.fromOffset(7, 6)
	close.Activated:Connect(handle.Close)
	handle.CloseButton = close
	if options.Content then
		local content = UI.label(ctx, { Size = UDim2.new(1, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = 13, LayoutOrder = 2, Parent = card }, "SubText", "Font")
		content.Text = tostring(options.Content)
	end
	if options.Buttons then
		Dialog.Buttons(ctx, card, options.Buttons, handle, 3)
	end
	scale.Scale = 1 - anim:Offset(0.1, "Popup")
	anim:Play("Popup", scale, { Scale = 1 })
	if typeof(options.Duration) == "number" and options.Duration > 0 then
		task.delay(options.Duration, handle.Close)
	end
	return handle
end

return Popup
