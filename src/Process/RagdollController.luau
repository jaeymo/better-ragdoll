--!strict
local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local BlueprintRegistry = require(script.Parent.Parent.Blueprint)
local Constants = require(script.Parent.Parent.Constants)
local Ragdoll = require(script.Parent.Parent.Ragdoll)

type Ragdolls = { [Model]: Ragdoll.Ragdoll }

type RegisterRagdoll = (ragdoll: Ragdoll.Ragdoll) -> ()

local REPLICATION_TIMEOUT = 10

local RagdollController = {}

export type RagdollController = typeof(RagdollController)

function RagdollController.Start(self: RagdollController, ragdolls: Ragdolls, registerRagdoll: RegisterRagdoll)
	CollectionService:GetInstanceAddedSignal(Constants.RAGDOLL_TAG):Connect(function(instance: Instance)
		self:_onRagdollReplicated(instance, ragdolls, registerRagdoll)
	end)

	CollectionService:GetInstanceRemovedSignal(Constants.RAGDOLL_TAG):Connect(function(instance: Instance)
		local ragdoll = ragdolls[instance :: Model]
		if ragdoll then
			ragdoll:Destroy()
		end
	end)

	for _, instance in CollectionService:GetTagged(Constants.RAGDOLL_TAG) do
		task.defer(self._onRagdollReplicated, self, instance, ragdolls, registerRagdoll)
	end

	task.spawn(function()
		local remote = (script.Parent :: Instance):WaitForChild(Constants.REMOTE_NAME, math.huge) :: RemoteEvent

		remote.OnClientEvent:Connect(function(ragdollOwner: Model?, requestId: number, isRagdolled: boolean)
			local ragdoll = ragdollOwner and ragdolls[ragdollOwner]
			if ragdoll then
				ragdoll:_onServerReply(requestId, isRagdolled)
			end
		end)
	end)
end

function RagdollController.FollowRagdoll(self: RagdollController, ragdoll: Ragdoll.Ragdoll)
	self:_replaceCameraSubject(ragdoll.Humanoid, ragdoll.RagdollOwner:FindFirstChild("Head"))
end

function RagdollController.FollowHumanoid(self: RagdollController, ragdoll: Ragdoll.Ragdoll)
	self:_replaceCameraSubject(ragdoll.RagdollOwner:FindFirstChild("Head"), ragdoll.Humanoid)
end

-- Only takes over from the subject it expects, so cameras controlled by the experience are left alone.
function RagdollController._replaceCameraSubject(self: RagdollController, expected: Instance?, subject: Instance?)
	local camera = Workspace.CurrentCamera
	if camera and expected and subject and camera.CameraSubject == expected then
		camera.CameraSubject = subject :: any
	end
end

function RagdollController._onRagdollReplicated(
	self: RagdollController,
	instance: Instance,
	ragdolls: Ragdolls,
	registerRagdoll: RegisterRagdoll
)
	if not instance:IsA("Model") then
		return
	end

	local humanoid = instance:WaitForChild("Humanoid", REPLICATION_TIMEOUT)
	local rootPart = instance:WaitForChild("HumanoidRootPart", REPLICATION_TIMEOUT)
	local remote = (script.Parent :: Instance):WaitForChild(Constants.REMOTE_NAME, REPLICATION_TIMEOUT)

	if
		not humanoid
		or not humanoid:IsA("Humanoid")
		or not rootPart
		or not rootPart:IsA("BasePart")
		or not remote
		or not remote:IsA("RemoteEvent")
		or not instance:HasTag(Constants.RAGDOLL_TAG)
		or not instance:IsDescendantOf(game)
		or ragdolls[instance]
	then
		return
	end

	local blueprintName = instance:GetAttribute(Constants.BLUEPRINT_ATTRIBUTE)
	local blueprint = typeof(blueprintName) == "string" and BlueprintRegistry:GetByName(blueprintName) or nil
	local ragdoll = Ragdoll.fromServer(instance, humanoid, rootPart, blueprint, remote)

	registerRagdoll(ragdoll)

	ragdoll._janitor:Add(
		instance:GetAttributeChangedSignal(Constants.BLUEPRINT_ATTRIBUTE):Connect(function()
			ragdoll:Destroy()
			self:_onRagdollReplicated(instance, ragdolls, registerRagdoll)
		end),
		"Disconnect"
	)

	ragdoll:_synchronize(ragdoll:_isRagdolledOnServer())
end

return RagdollController
