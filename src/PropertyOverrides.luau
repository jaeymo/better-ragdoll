--!strict
type Override = {
	Instance: Instance,
	Property: string,
	Original: any,
	Applied: any,
}

type PropertyOverridesData = {
	_overrides: { Override },
	_lookup: { [Instance]: { [string]: Override } },
}

local PropertyOverrides = {}
PropertyOverrides.__index = PropertyOverrides

export type PropertyOverrides = typeof(setmetatable({} :: PropertyOverridesData, PropertyOverrides))

local function areEqual(value0: any, value1: any): boolean
	if value0 == value1 then
		return true
	end

	if typeof(value0) == "number" and typeof(value1) == "number" then
		return math.abs(value0 - value1) <= 1e-3
	end

	if typeof(value0) == "PhysicalProperties" and typeof(value1) == "PhysicalProperties" then
		return areEqual(value0.Density, value1.Density)
			and areEqual(value0.Friction, value1.Friction)
			and areEqual(value0.Elasticity, value1.Elasticity)
			and areEqual(value0.FrictionWeight, value1.FrictionWeight)
			and areEqual(value0.ElasticityWeight, value1.ElasticityWeight)
	end

	return false
end

function PropertyOverrides.new(): PropertyOverrides
	return setmetatable(
		{
			_overrides = {},
			_lookup = {},
		} :: PropertyOverridesData,
		PropertyOverrides
	)
end

function PropertyOverrides.Set(self: PropertyOverrides, instance: Instance, property: string, value: any)
	local target = instance :: any
	local current = target[property]
	if areEqual(current, value) then
		return
	end

	target[property] = value

	local instanceOverrides = self._lookup[instance]
	if not instanceOverrides then
		instanceOverrides = {}
		self._lookup[instance] = instanceOverrides
	end

	local existing = instanceOverrides[property]
	if existing then
		existing.Applied = value
		return
	end

	local override: Override = { Instance = instance, Property = property, Original = current, Applied = value }
	instanceOverrides[property] = override
	table.insert(self._overrides, override)
end

function PropertyOverrides.Restore(self: PropertyOverrides)
	local overrides = self._overrides
	self._overrides = {}
	self._lookup = {}

	for index = #overrides, 1, -1 do
		local override = overrides[index]
		local target = override.Instance :: any

		if areEqual(target[override.Property], override.Applied) then
			target[override.Property] = override.Original
		end
	end
end

return PropertyOverrides
