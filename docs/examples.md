---
sidebar_position: 3
---

# Examples
Here are a few common examples of how to use this Ragdoll package.

## R to Ragdoll
Press "R" to ragdoll locally.

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
	if gameProcessedEvent or input.KeyCode ~= Enum.KeyCode.R then
		return
	end

	local ragdoll = BetterRagdoll:GetLocalRagdoll()
	if not ragdoll then
		return
	end

	if ragdoll:IsRagdolled() then
		BetterRagdoll:DeactivateLocalRagdoll()
	else
		BetterRagdoll:ActivateLocalRagdoll()
	end
end)
```

## Stun
Ragdoll a character for a few seconds, from the server.

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)

local function stun(character: Model, duration: number)
	BetterRagdoll:ActivateRagdoll(character)

	task.delay(duration, function()
		BetterRagdoll:DeactivateRagdoll(character)
	end)
end
```

## Knockdown Blast
Explosions that knock characters over instead of killing them. They get back up once they stop moving.

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)

local function knockdownBlast(position: Vector3)
	local explosion = Instance.new("Explosion")
	explosion.Position = position
	explosion.DestroyJointRadiusPercent = 0

	explosion.Hit:Connect(function(part: BasePart)
		local character = part.Parent
		if character and character:IsA("Model") then
			BetterRagdoll:CollapseRagdoll(character)
		end
	end)

	explosion.Parent = workspace
end
```

## NPCs
Player characters are handled for you, but NPCs need to be added. This sets up everything tagged `NPC`.

```lua
--!strict
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)

local function onNPCAdded(npc: Instance)
	if npc:IsA("Model") then
		BetterRagdoll:AddRagdoll(npc)
	end
end

CollectionService:GetInstanceAddedSignal("NPC"):Connect(onNPCAdded)

for _, npc in CollectionService:GetTagged("NPC") do
	onNPCAdded(npc)
end
```

## Unequip Tools While Ragdolled

```lua
--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)

BetterRagdoll.RagdollActivated:Connect(function(ragdoll: BetterRagdoll.Ragdoll)
	ragdoll.Humanoid:UnequipTools()
end)
```

## Waiting for a Ragdoll to End
Every `Ragdoll` has its own signals too.

```lua
--!strict
local ragdoll = BetterRagdoll:GetRagdoll(character)
if ragdoll and ragdoll:IsRagdolled() then
	ragdoll.RagdollEnded:Wait()
end

print("Back on their feet")
```

## Ragdolled Attribute
Setting the `Ragdolled` attribute on the server works the same as calling the methods. Handy for admin commands or anything that already deals with attributes.

```lua
character:SetAttribute("Ragdolled", true)
```

On the client, use the methods instead. Setting the attribute there can cause replication issues.

## Custom Blueprints
Blueprints change joint limits, collisions and attachment offsets for specific characters. Newer blueprints take priority, so this one wins over the default R15 blueprint for anything tagged `Robot`.

```lua
--!strict
BetterRagdoll:AddBlueprint({
	Name = "StiffNeck",

	Sockets = {
		Head = { MaxFrictionTorque = 300, UpperAngle = 10, TwistLowerAngle = -10, TwistUpperAngle = 10 },
	},

	NoCollisionPairs = {
		{ Limb0 = "LeftHand", Limb1 = "LeftUpperArm" },
	},

	CFrameOverrides = {
		Head = { C0 = CFrame.new(0, 0.8, 0), C1 = CFrame.new(0, -0.6, 0) },
	},

	DoesSatisfyRequirements = function(model: Model): boolean
		return model:HasTag("Robot")
	end,
})
```

Limits are relative to the `C0` and `C1` of a `Motor6D`, or the attachments of an `AnimationConstraint`. Joints you leave out of `Sockets` use Roblox's default `BallSocketConstraint` limits, not the ones from the R15 blueprint.

Register blueprints before characters are added. To apply one to a character that already has a ragdoll, pass it to [`AddRagdoll`](/api/BetterRagdoll#AddRagdoll).
