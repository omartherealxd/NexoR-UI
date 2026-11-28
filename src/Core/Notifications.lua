-- NexoR | Core/Notifications | Origin: original NexoR module.
local Creator = require(script.Parent.Creator)
local Signal = require(script.Parent.Signal)
local UI = require(script.Parent.UI)

local Notifications = {}
Notifications.Types = { "Success", "Error", "Warning", "Info", "Custom" }
Notifications.Positions = { "TopRight", "TopLeft", "BottomRight", "BottomLeft" }
local MAX_VISIBLE = 5
local WIDTH = 280

local Center = {}
Center.__index = Center

function Notifications.new(ctx, gui)
	local self = setmetatable({
		ctx = ctx, gui = gui, holders = {}, active = {}, History = {}, Changed = Signal.new(),
		Prefs = { enabled = true, position = "BottomRight", duration = 4 },
	}, Center)
	for _, position in ipairs(Notifications.Positions) do
		local top, right = position:sub(1, 3) == "Top", position:sub(-5) == "Right"
		local holder = Creator.new("Frame", {
			Name = "Notifications" .. position,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(right and 1 or 0, top and 0 or 1),
			Position = UDim2.new(right and 1 or 0, right and -12 or 12, top and 0 or 1, top and 12 or -12),
			Size = UDim2.new(0, WIDTH, 1, -24),
			Parent = gui,
		})
		Creator.new("UIListLayout", {
			Padding = UDim.new(0, 8),
			VerticalAlignment = top and Enum.VerticalAlignment.Top or Enum.VerticalAlignment.Bottom,
			Parent = holder,
		})
		self.holders[position] = holder
		self.active[position] = {}
	end
	return self
end

function Center:SetPreference(key, value)
	if key == "enabled" and typeof(value) == "boolean" then
		self.Prefs.enabled = value
	elseif key == "position" and table.find(Notifications.Positions, value) then
		self.Prefs.position = value
	elseif key == "duration" and typeof(value) == "number" and value >= 0 and value <= 60 then
		self.Prefs.duration = value
	end
end

function Center:Push(options)
	options = options or {}
	local ctx, theme, anim = self.ctx, self.ctx.theme, self.ctx.anim
	local kind = table.find(Notifications.Types, options.Type) and options.Type or "Info"
	local entry = { Type = kind, Title = tostring(options.Title or kind), Description = tostring(options.Description or ""), Time = os.time() }
	table.insert(self.History, 1, entry)
	self.History[31] = nil
	self.Changed:Fire()
	if not self.Prefs.enabled and not options.Force then
		return nil
	end

	local position = table.find(Notifications.Positions, options.Position) and options.Position or self.Prefs.position
	local duration = typeof(options.Duration) == "number" and math.max(0, options.Duration) or self.Prefs.duration
	local accent = function(t)
		if typeof(options.Color) == "Color3" then
			return options.Color
		end
		return t[kind == "Custom" and "Primary" or kind]
	end

	self._order = (self._order or 0) + 1
	local slot = Creator.new("Frame", {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = self._order, Parent = self.holders[position],
	})
	-- A plain Frame (slides in and out); CanvasGroup with AutomaticSize is avoided on purpose.
	local card = Creator.new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = slot })
	theme:Bind(card, { BackgroundColor3 = "Panel" })
	UI.corner(ctx, card)
	UI.stroke(ctx, card)
	local bar = Creator.new("Frame", { Position = UDim2.fromOffset(5, 8), Size = UDim2.new(0, 3, 1, -16), Parent = card })
	Creator.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = bar })
	theme:Bind(bar, { BackgroundColor3 = accent })
	local body = Creator.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = card })
	UI.padding(body, 10, 34, 12, options.Icon and 40 or 14)
	UI.list(body, 2)
	if options.Icon then
		local Icons = require(script.Parent.Icons)
		local icon = Icons.Create(ctx, options.Icon, 18, accent, card)
		icon.Position = UDim2.fromOffset(14, 12)
	end
	local title = UI.label(ctx, { Text = entry.Title, Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 1, Parent = body }, "Text", "FontBold")
	if entry.Description ~= "" then
		UI.label(ctx, { Text = entry.Description, TextSize = 12, Size = UDim2.new(1, 0, 0, 14), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, LayoutOrder = 2, Parent = body }, "SubText")
	end

	local away = UDim2.fromOffset((position:sub(-5) == "Right" and 1 or -1) * (WIDTH + 24), 0)
	local list = self.active[position]
	local handle = { Instance = slot, Title = title.Text, Dismissed = false, Position = position }
	function handle.Dismiss()
		if handle.Dismissed then
			return
		end
		handle.Dismissed = true
		local i = table.find(list, handle)
		if i then
			table.remove(list, i)
		end
		anim:Play("Notification", card, { Position = away }, function()
			slot:Destroy()
		end)
	end

	local close = Creator.new("TextButton", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(28, 28), Parent = card })
	local Icons = require(script.Parent.Icons)
	local x = Icons.Create(ctx, "x", 10, "SubText", close)
	x.Position = UDim2.fromOffset(9, 9)
	close.Activated:Connect(handle.Dismiss)

	card.Position = anim:IsEnabled("Notification") and away or UDim2.new()
	anim:Play("Notification", card, { Position = UDim2.new() })

	table.insert(list, handle)
	while #list > MAX_VISIBLE do
		list[1].Dismiss()
	end
	if duration > 0 then
		local timer = Creator.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -3), Size = UDim2.new(1, -20, 0, 2), Parent = card })
		theme:Bind(timer, { BackgroundColor3 = accent })
		if anim.Enabled then
			game:GetService("TweenService"):Create(timer, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
		end
		task.delay(duration, handle.Dismiss)
	end
	return handle
end

function Center:Clear()
	for _, list in pairs(self.active) do
		for _, handle in ipairs(table.clone(list)) do
			handle.Dismiss()
		end
	end
	table.clear(self.History)
	self.Changed:Fire()
end

-- Called when the window is destroyed; pending timers become no-ops.
function Center:Destroy()
	for _, list in pairs(self.active) do
		for _, handle in ipairs(list) do
			handle.Dismissed = true
		end
		table.clear(list)
	end
	self.Changed:Destroy()
end

function Center:Count()
	local total = 0
	for _, list in pairs(self.active) do
		total = total + #list
	end
	return total
end

return Notifications
