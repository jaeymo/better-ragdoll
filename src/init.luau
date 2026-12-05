--!strict

-- -----------------------------------------------------------------------------
--                    AJU-Compatible Ragdoll System                           --
-- Supports both R6 and R15 characters, with or without Avatar Joint Upgrade. --
-- Works with both Motor6Ds and AnimationConstraints, using each character's  --
-- existing joints to handle ragdolling and recovery.                         --
--                                                                            --
-- Require this module on both the server and client.                         --
--                                                                            --
-- License:                                                                   --
--   MIT                                                                      --
--                                                                            --
-- Authors:                                                                   --
--   Jaeymo <jaey.cyber@gmail.com>                                            --
--                                                                            --
-- Credits:                                                                   --
--   DanCodes and Leostormer - ragdoll-system                				  --
--   Rookstun - Ragdoll Solution (https://devforum.roblox.com/t/1738685)      --
--                                      								      --
-- -----------------------------------------------------------------------------

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local packages = script.Parent

local BlueprintRegistry = require(script.Blueprint)
local Constants = require(script.Constants)
local Ragdoll = require(script.Ragdoll)
local RagdollController = require(script.Process.RagdollController)
local RagdollService = require(script.Process.RagdollService)
local Signal = require(packages.Signal)
local Types = require(script.Types)

-- Export signal types here so wally-package-types includes it
export type Signal<T...> = Signal.Signal<T...>

export type Connection = Signal.Connection

export type Ragdoll = Ragdoll.Ragdoll

export type Blueprint = Types.Blueprint

export type SocketDefinition = Types.SocketDefinition

export type JointFrames = Types.JointFrames

export type LimbPair = Types.LimbPair

--[=[
	@class BetterRagdoll

	Require this once on the server and once on the client. Player characters are set up automatically.
]=]

--[=[
	@interface Blueprint
	@within BetterRagdoll
	.Name string -- Must be unique.
	.Sockets { [string]: SocketDefinition } -- Keyed by joint name.
	.CFrameOverrides { [string]: JointFrames }?
	.NoCollisionPairs { LimbPair }?
	.DoesSatisfyRequirements (ragdollOwner: Model) -> boolean -- Picks which characters this blueprint applies to.
]=]

--[=[
	@interface SocketDefinition
	@within BetterRagdoll
	.MaxFrictionTorque number
	.UpperAngle number
	.TwistLowerAngle number
	.TwistUpperAngle number
]=]

--[=[
	@interface JointFrames
	@within BetterRagdoll
	.C0 CFrame
	.C1 CFrame
]=]

--[=[
	@interface LimbPair
	@within BetterRagdoll
	.Limb0 string
	.Limb1 string
]=]

--[=[
	@interface Signal
	@within BetterRagdoll
	.Connect (self, fn: (T...) -> ()) -> Connection
	.Once (self, fn: (T...) -> ()) -> Connection
	.Wait (self) -> T...
	.Fire (self, T...) -> ()
	.FireDeferred (self, T...) -> ()
	.GetConnections (self) -> { Connection }
	.DisconnectAll (self) -> ()
	.Destroy (self) -> ()

	Exported as `BetterRagdoll.Signal<T...>`. This is [sleitnick's Signal](https://sleitnick.github.io/RbxUtil/api/Signal/), re-exported so you can type your own code with it.

	```lua
	local connection: BetterRagdoll.Connection = BetterRagdoll.RagdollActivated:Connect(function(ragdoll)
		print(ragdoll.RagdollOwner.Name, "ragdolled")
	end)
	```
]=]

--[=[
	@interface Connection
	@within BetterRagdoll
	.Connected boolean
	.Disconnect (self) -> ()
	.Destroy (self) -> () -- Same as `Disconnect`.
]=]

--[=[
	Fires whenever any ragdoll is activated.
	@prop RagdollActivated Signal<Ragdoll>
	@within BetterRagdoll
	@readonly
]=]

--[=[
	Fires whenever any ragdoll is deactivated.
	@prop RagdollDeactivated Signal<Ragdoll>
	@within BetterRagdoll
	@readonly
]=]

--[=[
	Fires when the local player's ragdoll is activated.
	@prop LocalRagdollActivated Signal<Ragdoll>
	@within BetterRagdoll
	@readonly
]=]

--[=[
	Fires whenever the local player's ragdoll is deactivated.
	@prop LocalRagdollDeactivated Signal<Ragdoll>
	@within BetterRagdoll
	@readonly
]=]

--[=[
	Reference to the base Blueprint class.
	@prop Blueprint Blueprint
	@within BetterRagdoll
	@readonly
]=]

--[=[
	Reference to the base Ragdoll class.
	@prop Ragdoll Ragdoll
	@within BetterRagdoll
	@readonly
]=]

--[=[
	The current semantic version of BetterRagdoll.
	@prop Version string
	@within BetterRagdoll
	@readonly
]=]

--[=[
	Internal cache mapping character models to active ragdoll instances.
	@prop _ragdolls { [Model]: Ragdoll }
	@within BetterRagdoll
	@private
]=]
local BetterRagdoll = {
	RagdollActivated = Signal.new() :: Signal<Ragdoll>,
	RagdollDeactivated = Signal.new() :: Signal<Ragdoll>,
	LocalRagdollActivated = Signal.new() :: Signal<Ragdoll>,
	LocalRagdollDeactivated = Signal.new() :: Signal<Ragdoll>,
	Blueprint = require(script.Blueprint),
	Ragdoll = require(script.Ragdoll),
	Version = "0.2.0",
	_ragdolls = {} :: { [Model]: Ragdoll },
}

export type BetterRagdoll = typeof(BetterRagdoll)

--[=[
	Returns the ragdoll corresponding to the model, if it exists.

	@method GetRagdoll
	@within BetterRagdoll
	@param ragdollOwner Model
	@return Ragdoll?
]=]
function BetterRagdoll.GetRagdoll(self: BetterRagdoll, ragdollOwner: Model): Ragdoll?
	return self._ragdolls[ragdollOwner]
end

--[=[
	Returns the ragdoll corresponding to a player's character, if it exists.

	@method GetRagdollFromPlayer
	@within BetterRagdoll
	@param player Player
	@return Ragdoll?
]=]
function BetterRagdoll.GetRagdollFromPlayer(self: BetterRagdoll, player: Player): Ragdoll?
	local character = player.Character
	return character and self._ragdolls[character]
end

--[=[
	Returns the local player's ragdoll, if it exists.

	@method GetLocalRagdoll
	@within BetterRagdoll
	@client
	@return Ragdoll?
]=]
function BetterRagdoll.GetLocalRagdoll(self: BetterRagdoll): Ragdoll?
	local localPlayer = Players.LocalPlayer :: Player?
	return localPlayer and self:GetRagdollFromPlayer(localPlayer)
end

--[=[
	Activates the model's ragdoll. Does nothing if the model has no ragdoll.

	@method ActivateRagdoll
	@within BetterRagdoll
	@param ragdollOwner Model
]=]
function BetterRagdoll.ActivateRagdoll(self: BetterRagdoll, ragdollOwner: Model)
	local ragdoll = self:GetRagdoll(ragdollOwner)
	if ragdoll then
		ragdoll:ActivateRagdoll()
	end
end

--[=[
	Activates the local player's ragdoll.

	@method ActivateLocalRagdoll
	@within BetterRagdoll
	@client
]=]
function BetterRagdoll.ActivateLocalRagdoll(self: BetterRagdoll)
	local ragdoll = self:GetLocalRagdoll()
	if ragdoll then
		ragdoll:ActivateRagdoll()
	end
end

--[=[
	Ragdolls the model until it comes to rest. Dead characters are anchored instead of recovering.

	@method CollapseRagdoll
	@within BetterRagdoll
	@param ragdollOwner Model
]=]
function BetterRagdoll.CollapseRagdoll(self: BetterRagdoll, ragdollOwner: Model)
	local ragdoll = self:GetRagdoll(ragdollOwner)
	if ragdoll then
		ragdoll:CollapseRagdoll()
	end
end

--[=[
	Collapses the local player's ragdoll.

	@method CollapseLocalRagdoll
	@within BetterRagdoll
	@client
]=]
function BetterRagdoll.CollapseLocalRagdoll(self: BetterRagdoll)
	local ragdoll = self:GetLocalRagdoll()
	if ragdoll then
		ragdoll:CollapseRagdoll()
	end
end

--[=[
	Recovers the model from its ragdoll.

	@method DeactivateRagdoll
	@within BetterRagdoll
	@param ragdollOwner Model
]=]
function BetterRagdoll.DeactivateRagdoll(self: BetterRagdoll, ragdollOwner: Model)
	local ragdoll = self:GetRagdoll(ragdollOwner)
	if ragdoll then
		ragdoll:DeactivateRagdoll()
	end
end

--[=[
	Recovers the local player's character from its ragdoll.

	@method DeactivateLocalRagdoll
	@within BetterRagdoll
	@client
]=]
function BetterRagdoll.DeactivateLocalRagdoll(self: BetterRagdoll)
	local ragdoll = self:GetLocalRagdoll()
	if ragdoll then
		ragdoll:DeactivateRagdoll()
	end
end

--[=[
	Sets up a model to ragdoll. Use this for NPCs and custom characters.

	The model needs a `Humanoid` and a `HumanoidRootPart`. If no blueprint is passed, the first registered one that matches is used.
	Returns `nil` if the model can't ragdoll.

	Clients can't add ragdolls to player characters or anything the server already set up.

	@method AddRagdoll
	@within BetterRagdoll
	@param ragdollOwner Model
	@param blueprint Blueprint?
	@return Ragdoll?
]=]
function BetterRagdoll.AddRagdoll(self: BetterRagdoll, ragdollOwner: Model, blueprint: Blueprint?): Ragdoll?
	local existing = self._ragdolls[ragdollOwner]

	if self:_isSetUpByServer(ragdollOwner) then
		if blueprint or not existing then
			warn(`[{script.Name}] The ragdoll of {ragdollOwner:GetFullName()} can only be added by the server`)
		end

		return existing
	end

	if existing and not blueprint then
		return existing
	end

	local humanoid = ragdollOwner:FindFirstChildOfClass("Humanoid")
	local rootPart = ragdollOwner:FindFirstChild("HumanoidRootPart")
	if not humanoid or not rootPart or not rootPart:IsA("BasePart") then
		warn(`[{script.Name}] {ragdollOwner:GetFullName()} needs a Humanoid and a HumanoidRootPart to ragdoll`)
		return nil
	end

	if blueprint and not blueprint.DoesSatisfyRequirements(ragdollOwner) then
		warn(`[{script.Name}] {ragdollOwner:GetFullName()} does not satisfy blueprint "{blueprint.Name}"`)
		return nil
	end

	local matchingBlueprint = blueprint or BlueprintRegistry:GetMatching(ragdollOwner)
	if not matchingBlueprint then
		warn(`[{script.Name}] No blueprint matches {ragdollOwner:GetFullName()}`)
		return nil
	end

	self:RemoveRagdoll(ragdollOwner)

	local ragdoll = Ragdoll.new(ragdollOwner, humanoid, rootPart, matchingBlueprint)
	self:_register(ragdoll)

	if RunService:IsServer() then
		ragdollOwner:SetAttribute(Constants.BLUEPRINT_ATTRIBUTE, matchingBlueprint.Name)
		ragdollOwner:AddTag(Constants.RAGDOLL_TAG)
	end

	return ragdoll
end

--[=[
	Recovers the model and removes everything that was added to it.

	@method RemoveRagdoll
	@within BetterRagdoll
	@param ragdollOwner Model
]=]
function BetterRagdoll.RemoveRagdoll(self: BetterRagdoll, ragdollOwner: Model)
	local ragdoll = self._ragdolls[ragdollOwner]
	if not ragdoll then
		return
	end

	if self:_isSetUpByServer(ragdollOwner) then
		warn(`[{script.Name}] The ragdoll of {ragdollOwner:GetFullName()} can only be removed by the server`)
		return
	end

	ragdoll:Destroy()
end

--[=[
	Registers a custom blueprint. Newer blueprints take priority over older ones, including the defaults.

	Errors if a blueprint with the same name already exists.

	@method AddBlueprint
	@within BetterRagdoll
	@param blueprint Blueprint
]=]
function BetterRagdoll.AddBlueprint(self: BetterRagdoll, blueprint: Blueprint)
	BlueprintRegistry:Add(blueprint)
end

function BetterRagdoll._register(self: BetterRagdoll, ragdoll: Ragdoll)
	local ragdollOwner = ragdoll.RagdollOwner
	self._ragdolls[ragdollOwner] = ragdoll

	ragdoll.RagdollStarted:Connect(function()
		self.RagdollActivated:Fire(ragdoll)

		if ragdoll:_isLocal() then
			RagdollController:FollowRagdoll(ragdoll)
			self.LocalRagdollActivated:Fire(ragdoll)
		end
	end)

	ragdoll.RagdollEnded:Connect(function()
		self.RagdollDeactivated:Fire(ragdoll)

		if ragdoll:_isLocal() then
			RagdollController:FollowHumanoid(ragdoll)
			self.LocalRagdollDeactivated:Fire(ragdoll)
		end
	end)

	ragdoll.Destroying:Connect(function()
		self._ragdolls[ragdollOwner] = nil

		if RunService:IsServer() then
			ragdollOwner:RemoveTag(Constants.RAGDOLL_TAG)
			ragdollOwner:SetAttribute(Constants.BLUEPRINT_ATTRIBUTE, nil)
		end
	end)

	ragdoll._janitor:Add(
		ragdollOwner.Destroying:Connect(function()
			ragdoll:Destroy()
		end),
		"Disconnect"
	)
end

function BetterRagdoll._isSetUpByServer(self: BetterRagdoll, ragdollOwner: Model): boolean
	if RunService:IsServer() then
		return false
	end

	return ragdollOwner:HasTag(Constants.RAGDOLL_TAG) or Players:GetPlayerFromCharacter(ragdollOwner) ~= nil
end

if RunService:IsServer() then
	RagdollService:Start(BetterRagdoll._ragdolls, function(character: Model)
		BetterRagdoll:AddRagdoll(character)
	end)
else
	RagdollController:Start(BetterRagdoll._ragdolls, function(ragdoll: Ragdoll)
		BetterRagdoll:_register(ragdoll)
	end)
end

return BetterRagdoll
