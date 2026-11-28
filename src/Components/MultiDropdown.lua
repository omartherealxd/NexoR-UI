-- NexoR | Components/MultiDropdown | Origin: original NexoR component.
local Dropdown = require(script.Parent.Dropdown)

return function(ctx, container, options)
	return Dropdown(ctx, container, options, true)
end
