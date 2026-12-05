--!strict
local R15Ragdoll = require(script.R15Ragdoll)
local R6Ragdoll = require(script.R6Ragdoll)
local Types = require(script.Parent.Types)

type Blueprint = Types.Blueprint

local BlueprintRegistry = {
	_blueprints = { R15Ragdoll, R6Ragdoll } :: { Blueprint },
}

export type BlueprintRegistry = typeof(BlueprintRegistry)

function BlueprintRegistry.Add(self: BlueprintRegistry, blueprint: Blueprint)
	assert(self:GetByName(blueprint.Name) == nil, `A blueprint named "{blueprint.Name}" already exists`)

	-- Newer blueprints take priority so that custom ones win over the defaults
	table.insert(self._blueprints, 1, blueprint)
end

function BlueprintRegistry.GetByName(self: BlueprintRegistry, name: string): Blueprint?
	for _, blueprint in self._blueprints do
		if blueprint.Name == name then
			return blueprint
		end
	end

	return nil
end

function BlueprintRegistry.GetMatching(self: BlueprintRegistry, ragdollOwner: Model): Blueprint?
	for _, blueprint in self._blueprints do
		if blueprint.DoesSatisfyRequirements(ragdollOwner) then
			return blueprint
		end
	end

	return nil
end

return BlueprintRegistry
