-- (NEXOR_TARGET=src|dist|min selects what is audited.)
-- Finds GUI objects that would render with Roblox's default (unstyled) look.
local mock = dofile("tests/mock.lua")
local NexoR, TARGET = dofile("tests/target.lua")(mock)
local w = NexoR:CreateWindow()
mock.advance(10)

-- Create one of every transient surface.
w:Notify({ Title = "a", Description = "b", Icon = "bell" })
w:Dialog({ Title = "d", Content = "c" })
w:Confirm({ Title = "d" })
w:Popup({ Title = "p", Content = "c", Buttons = { { Name = "x" } } })
w:CreateRadialMenu({ Items = { { Name = "a" }, { Name = "b" } } }):Open()
local t = w:CreateTab({ Name = "Audit" })
local b = t:CreateButton({ Name = "tip", Tooltip = "x", ButtonText = "Go" })
b.Instance.MouseEnter:Fire()
t:CreateSearch({ Name = "s", Items = { "abc" } }).Box.Text = "a"
t:CreateDropdown({ Name = "d", Options = { "a" } }):Open()
mock.advance(1)

local TEXT = { TextLabel = true, TextButton = true, TextBox = true }
local BACKGROUND = { Frame = true, TextButton = true, TextBox = true, CanvasGroup = true, ScrollingFrame = true, TextLabel = true, ImageLabel = true }
local problems, checked = {}, 0
local function path(i)
	local parts = {}
	while i and i ~= mock.player do
		table.insert(parts, 1, i.Name)
		i = i.Parent
	end
	return table.concat(parts, "/")
end
for _, gui in ipairs({ w.Gui, w.Overlay }) do
	for _, d in ipairs(gui:GetDescendants()) do
		local class = mock.class(d)
		checked = checked + 1
		if BACKGROUND[class] and d.BackgroundTransparency ~= 1 and d.BackgroundColor3 == nil then
			table.insert(problems, "unstyled background: " .. class .. " " .. path(d))
		end
		if TEXT[class] and (d.Text ~= "" or class == "TextBox") then
			if d.TextColor3 == nil then
				table.insert(problems, "no text color: " .. class .. " " .. path(d) .. " '" .. d.Text .. "'")
			end
			if d.Font == nil then
				table.insert(problems, "default font: " .. class .. " " .. path(d) .. " '" .. d.Text .. "'")
			end
		end
		if class == "UIStroke" and d.Color == nil then
			table.insert(problems, "uncolored stroke: " .. path(d))
		end
		if class == "ScrollingFrame" and d.ScrollBarImageColor3 == nil and d.ScrollBarThickness ~= 0 then
			table.insert(problems, "default scrollbar color: " .. path(d))
		end
		if d:IsA("GuiObject") and d.Rotation ~= 0 then
			local ancestor = d.Parent
			while ancestor and mock.class(ancestor) ~= "CanvasGroup" do
				if mock.class(ancestor) == "ScrollingFrame" then
					table.insert(problems, "rotated object inside a scroll area (not clipped by Roblox): " .. path(d))
					break
				end
				ancestor = ancestor.Parent
			end
		end
	end
end
-- Layout pitfalls: positions a UIListLayout overrides, and objects that would be 0x0.
local zero = UDim2.new(0, 0, 0, 0)
for _, gui in ipairs({ w.Gui, w.Overlay }) do
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("GuiObject") then
			local parent = d.Parent
			if parent:FindFirstChildOfClass("UIListLayout") then
				local anchor = d.AnchorPoint
				if d.Position ~= zero or (anchor and anchor ~= Vector2.new(0, 0)) then
					table.insert(problems, "position ignored by UIListLayout: " .. path(d))
				end
			end
			local class = mock.class(d)
			local automatic = d.AutomaticSize ~= Enum.AutomaticSize.None
			if d.Size == zero and not automatic and d.Visible and class ~= "ScreenGui" then
				local shown = (TEXT[class] and d.Text ~= "") or class == "ImageLabel" or d.BackgroundTransparency ~= 1
				if shown then
					table.insert(problems, "zero size: " .. class .. " " .. path(d))
				end
			end
		end
	end
end
local seen, unique = {}, {}
for _, p in ipairs(problems) do
	local key = p:gsub("'.*'", ""):gsub("/%d+", "")
	if not seen[key] then
		seen[key] = true
		table.insert(unique, p)
	end
end
print(#problems .. " problems (" .. #unique .. " distinct) in " .. checked .. " objects")
for i = 1, math.min(#unique, 40) do
	print("  " .. unique[i])
end
for _, e in ipairs(mock.errors) do
	print("THREAD", e)
end
os.exit((#problems == 0 and #mock.errors == 0) and 0 or 1)
