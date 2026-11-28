-- NexoR | Core/InputRouter | Origin: original NexoR module.
-- One set of UserInputService connections per window: drags, hotkeys and key capture share them.
local UserInputService = game:GetService("UserInputService")

local Router = {}
Router.__index = Router

function Router.new(maid)
	local self = setmetatable({ _keys = {}, _drag = nil, _capture = nil }, Router)
	maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
		self:_began(input, processed)
	end))
	maid:Give(UserInputService.InputChanged:Connect(function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
		if input == drag.input or (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then
			drag.move(input.Position)
		end
	end))
	maid:Give(UserInputService.InputEnded:Connect(function(input)
		local drag = self._drag
		if not drag then
			return
		end
		local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1
		if input == drag.input or (mouse and input.UserInputType == Enum.UserInputType.MouseButton1) then
			self._drag = nil
			if drag.stop then
				drag.stop(input.Position)
			end
		end
	end))
	return self
end

function Router.isPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function Router:Drag(input, move, stop)
	self._drag = { input = input, move = move, stop = stop }
end

function Router:_began(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if self._capture then
		local capture = self._capture
		self._capture = nil
		capture(input.KeyCode)
		return
	end
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	for _, binding in ipairs(table.clone(self._keys)) do
		local key = binding.get()
		if key and key ~= Enum.KeyCode.Unknown and input.KeyCode == key then
			task.spawn(binding.fn)
		end
	end
end

-- get() returns the KeyCode to listen for. Returns an unbind function.
function Router:BindKey(get, fn)
	local binding = { get = get, fn = fn }
	table.insert(self._keys, binding)
	return function()
		local i = table.find(self._keys, binding)
		if i then
			table.remove(self._keys, i)
		end
	end
end

function Router:Capture(fn)
	self._capture = fn
end

return Router
