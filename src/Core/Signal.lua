-- NexoR | Core/Signal | Origin: original NexoR module.
local Signal = {}
Signal.__index = Signal

function Signal.new()
	return setmetatable({ _nodes = {} }, Signal)
end

function Signal:Connect(fn)
	local nodes = self._nodes
	local node = { fn = fn }
	table.insert(nodes, node)
	return {
		Disconnect = function()
			local i = table.find(nodes, node)
			if i then
				table.remove(nodes, i)
			end
		end,
	}
end

function Signal:Fire(...)
	for _, node in ipairs(table.clone(self._nodes)) do
		local ok, err = pcall(node.fn, ...)
		if not ok then
			warn("[NexoR] event handler error: " .. tostring(err))
		end
	end
end

function Signal:Destroy()
	table.clear(self._nodes)
end

return Signal
