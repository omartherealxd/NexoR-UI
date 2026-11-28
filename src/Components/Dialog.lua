-- NexoR | Components/Dialog | Origin: original NexoR component (Dialog and Confirm).
local Core = script.Parent.Parent.Core
local Creator = require(Core.Creator)
local UI = require(Core.UI)

local Dialog = {}

local function text(ctx, parent, order, value, key, args, size, color, font)
	local label = UI.label(ctx, { Size = UDim2.new(1, 0, 0, size + 4), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextSize = size, LayoutOrder = order, Parent = parent }, color, font)
	if key then
		ctx.loc:Bind(label, "Text", key, table.unpack(args or {}))
	else
		label.Text = tostring(value or "")
	end
	return label
end

-- Shared by Dialog and Popup: a button row from { Name|NameKey, Style, Callback, CloseOnClick }.
function Dialog.Buttons(ctx, parent, specs, handle, order)
	local row = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 32), LayoutOrder = order, Parent = parent })
	Creator.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for index, spec in ipairs(specs) do
		local button = UI.button(ctx, { Size = UDim2.fromOffset(0, 32), AutomaticSize = Enum.AutomaticSize.X, TextSize = 13, LayoutOrder = index, Parent = row }, spec.Style)
		UI.padding(button, 0, 14)
		if spec.NameKey then
			ctx.loc:Bind(button, "Text", spec.NameKey)
		else
			button.Text = spec.Name or "OK"
		end
		button.Activated:Connect(function()
			if handle.Closed then
				return
			end
			if spec.CloseOnClick ~= false then
				handle.Close()
			end
			UI.safe(spec.Callback)
		end)
		table.insert(handle.Buttons, button)
	end
end

-- options: Title|TitleKey, Content|ContentKey (+ContentArgs), Buttons
function Dialog.Open(ctx, options)
	local anim = ctx.anim
	local backdrop = Creator.new("TextButton", { Name = "Dialog", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 20, Parent = ctx.overlay })
	local card = Creator.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y, Active = true, Parent = backdrop })
	ctx.theme:Bind(card, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, card)
	UI.stroke(ctx, card)
	UI.padding(card, 16)
	UI.list(card, 10)
	local scale = Creator.new("UIScale", { Parent = card })

	local handle = { Instance = backdrop, Buttons = {}, Closed = false }
	function handle.Close()
		if handle.Closed then
			return
		end
		handle.Closed = true
		anim:Play("Popup", backdrop, { BackgroundTransparency = 1 })
		anim:Play("Popup", scale, { Scale = 1 - anim:Offset(0.1, "Popup") }, function()
			backdrop:Destroy()
		end)
	end
	handle.Title = text(ctx, card, 1, options.Title, options.TitleKey, nil, 16, "Text", "FontBold")
	if options.Content or options.ContentKey then
		handle.Content = text(ctx, card, 2, options.Content, options.ContentKey, options.ContentArgs, 13, "SubText", "Font")
	end
	Dialog.Buttons(ctx, card, options.Buttons or { { NameKey = "common.ok", Style = "primary" } }, handle, 3)

	scale.Scale = 1 - anim:Offset(0.1, "Popup")
	anim:Play("Popup", scale, { Scale = 1 })
	anim:Play("Popup", backdrop, { BackgroundTransparency = 0.45 })
	return handle
end

-- options: Title, Content, ConfirmText, CancelText, Danger, OnConfirm, OnCancel
function Dialog.Confirm(ctx, options)
	local specs = {
		{ Name = options.CancelText, NameKey = not options.CancelText and "common.cancel" or nil, Callback = options.OnCancel },
		{ Name = options.ConfirmText, NameKey = not options.ConfirmText and "common.confirm" or nil, Style = options.Danger and "danger" or "primary", Callback = options.OnConfirm },
	}
	local merged = table.clone(options)
	merged.Buttons = specs
	return Dialog.Open(ctx, merged)
end

return Dialog
