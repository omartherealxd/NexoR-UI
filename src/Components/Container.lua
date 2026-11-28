-- NexoR | Components/Container | Origin: tab/section container pattern adapted from WindUI (re-implemented).
local Container = {}
Container.__index = Container

function Container.new(ctx, frame, page)
	return setmetatable({ ctx = ctx, Frame = frame, Page = page, Elements = {}, _next = 0 }, Container)
end

-- Adds Create<Name>(options) to every tab and section.
function Container.Register(name, constructor)
	Container["Create" .. name] = function(self, options)
		options = options or {}
		local element = constructor(self.ctx, self, options)
		if options.Flag then
			self.ctx.window:_registerFlag(options.Flag, element)
		end
		return element
	end
end

function Container:NextOrder()
	self._next = self._next + 1
	return self._next
end

function Container:Add(element)
	table.insert(self.Elements, element)
end

function Container:Remove(element)
	local i = table.find(self.Elements, element)
	if i then
		table.remove(self.Elements, i)
	end
end

-- Shows only elements whose text contains query (lowercase). Returns true if anything matched.
function Container:Filter(query)
	local any = false
	for _, element in ipairs(self.Elements) do
		local match = query == "" or string.find(element:SearchText(), query, 1, true) ~= nil
		if element.Kind == "Section" then
			local inner = element:Filter(match and "" or query)
			match = match or inner
		end
		element:SetFiltered(not match)
		any = any or match
	end
	return any
end

return Container
