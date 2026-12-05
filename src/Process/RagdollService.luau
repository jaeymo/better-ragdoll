--!strict
local Players = game:GetService("Players")

local Constants = require(script.Parent.Parent.Constants)
local Ragdoll = require(script.Parent.Parent.Ragdoll)

type Ragdolls = { [Model]: Ragdoll.Ragdoll }

type AddRagdoll = (character: Model) -> ()

local RagdollService = {}

export type RagdollService = typeof(RagdollService)

function RagdollService.Start(self: RagdollService, ragdolls: Ragdolls, addRagdoll: AddRagdoll)
	local remote = Instance.new("RemoteEvent")
	remote.Name = Constants.REMOTE_NAME
	remote.Parent = script.Parent

	remote.OnServerEvent:Connect(function(player: Player, requestId: unknown, action: unknown)
		local character = player.Character
		if character and typeof(requestId) == "number" then
			local isRagdolled = self:_applyRequest(ragdolls[character], action)
			remote:FireClient(player, character, requestId, isRagdolled)
		end
	end)

	Players.PlayerAdded:Connect(function(player: Player)
		self:_onPlayerAdded(player, ragdolls, addRagdoll)
	end)

	for _, player in Players:GetPlayers() do
		task.defer(self._onPlayerAdded, self, player, ragdolls, addRagdoll)
	end
end

function RagdollService._applyRequest(self: RagdollService, ragdoll: Ragdoll.Ragdoll?, action: unknown): boolean
	if not ragdoll then
		return false
	end

	if action == "Activate" then
		ragdoll:ActivateRagdoll()
	elseif action == "Collapse" then
		ragdoll:CollapseRagdoll()
	elseif action == "Deactivate" and not ragdoll:_isDead() then
		ragdoll:DeactivateRagdoll()
	end

	return ragdoll:IsRagdolled()
end

function RagdollService._onPlayerAdded(self: RagdollService, player: Player, ragdolls: Ragdolls, addRagdoll: AddRagdoll)
	player.CharacterAppearanceLoaded:Connect(function(character: Model)
		task.defer(function()
			if character.Parent and player.Character == character then
				addRagdoll(character)
			end
		end)
	end)

	player.CharacterRemoving:Connect(function(character: Model)
		local ragdoll = ragdolls[character]
		if ragdoll then
			ragdoll:Destroy()
		end
	end)

	local character = player.Character
	if character and player:HasAppearanceLoaded() then
		addRagdoll(character)
	end
end

return RagdollService
