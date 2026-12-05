--!strict
local Players = game:GetService("Players")

local Janitor = require(script.Parent.Parent.Janitor)
local JointRig = require(script.Parent.JointRig)
local PropertyOverrides = require(script.Parent.PropertyOverrides)
local Signal = require(script.Parent.Parent.Signal)
local Types = require(script.Parent.Types)

export type RagdollAction = "Activate" | "Deactivate" | "Collapse"

type RagdollData = {
	RagdollOwner: Model,
	Humanoid: Humanoid,
	HumanoidRootPart: BasePart,

	RagdollStarted: Signal.Signal<>,
	RagdollEnded: Signal.Signal<>,
	Destroying: Signal.Signal<>,

	_janitor: Janitor.Janitor,
	_jointRig: JointRig.JointRig,
	_lifetimeOverrides: PropertyOverrides.PropertyOverrides,
	_ragdollOverrides: PropertyOverrides.PropertyOverrides,
	_frozenOverrides: PropertyOverrides.PropertyOverrides,
	_remote: RemoteEvent?,
	_requestId: number,
	_answeredRequestId: number,
	_collapseId: number,
	_isRagdolled: boolean,
	_isCollapsed: boolean,
	_isJointRefreshQueued: boolean,
	_isDestroyed: boolean,
}

local RAGDOLLED_ATTRIBUTE = "Ragdolled"

local SERVER_STATE_ATTRIBUTE = "RagdolledOnServer"

local SETTLE_INTERVAL = 1
local SETTLE_DISTANCE = 2

local LIMB_PHYSICAL_PROPERTIES = PhysicalProperties.new(5, 0.7, 0.5, 100, 100)
local ROOT_PART_PHYSICAL_PROPERTIES = PhysicalProperties.new(0.01, 0, 0, 0, 0)

local ACCEPTABLE_RAGDOLL_STATES: { [Enum.HumanoidStateType]: boolean } = {
	[Enum.HumanoidStateType.Dead] = true,
	[Enum.HumanoidStateType.Physics] = true,
}

--[=[
	@class Ragdoll

	A character's ragdoll. Get one through [BetterRagdoll], don't construct it yourself.
]=]

--[=[
	@prop RagdollOwner Model
	@within Ragdoll
	@readonly
]=]

--[=[
	@prop Humanoid Humanoid
	@within Ragdoll
	@readonly
]=]

--[=[
	@prop HumanoidRootPart BasePart
	@within Ragdoll
	@readonly
]=]

--[=[
	Fires when the ragdoll is activated.
	@prop RagdollStarted Signal<>
	@within Ragdoll
	@readonly
]=]

--[=[
	Fires when the ragdoll is deactivated.
	@prop RagdollEnded Signal<>
	@within Ragdoll
	@readonly
]=]

--[=[
	Fires right before the ragdoll is destroyed.
	@prop Destroying Signal<>
	@within Ragdoll
	@readonly
]=]
local Ragdoll = {}
Ragdoll.__index = Ragdoll

export type Ragdoll = typeof(setmetatable({} :: RagdollData, Ragdoll))

local function construct(
	ragdollOwner: Model,
	humanoid: Humanoid,
	humanoidRootPart: BasePart,
	blueprint: Types.Blueprint?,
	remote: RemoteEvent?
): Ragdoll
	local janitor = Janitor.new()

	local self = setmetatable(
		{
			RagdollOwner = ragdollOwner,
			Humanoid = humanoid,
			HumanoidRootPart = humanoidRootPart,

			RagdollStarted = janitor:Add(Signal.new() :: Signal.Signal<>, "Destroy"),
			RagdollEnded = janitor:Add(Signal.new() :: Signal.Signal<>, "Destroy"),
			Destroying = janitor:Add(Signal.new() :: Signal.Signal<>, "Destroy"),

			_janitor = janitor,
			_jointRig = janitor:Add(JointRig.new(ragdollOwner, humanoidRootPart, blueprint), "Destroy"),
			_lifetimeOverrides = PropertyOverrides.new(),
			_ragdollOverrides = PropertyOverrides.new(),
			_frozenOverrides = PropertyOverrides.new(),
			_remote = remote,
			_requestId = 0,
			_answeredRequestId = 0,
			_collapseId = 0,
			_isRagdolled = false,
			_isCollapsed = false,
			_isJointRefreshQueued = false,
			_isDestroyed = false,
		} :: RagdollData,
		Ragdoll
	)

	janitor:Add(
		humanoid.StateChanged:Connect(function(oldState: Enum.HumanoidStateType, newState: Enum.HumanoidStateType)
			self:_onStateChanged(oldState, newState)
		end),
		"Disconnect"
	)

	janitor:Add(
		humanoid.Died:Connect(function()
			if not self:_isReplica() or self:_isLocal() then
				self:CollapseRagdoll()
			end
		end),
		"Disconnect"
	)

	return self
end

function Ragdoll.new(
	ragdollOwner: Model,
	humanoid: Humanoid,
	humanoidRootPart: BasePart,
	blueprint: Types.Blueprint
): Ragdoll
	local self = construct(ragdollOwner, humanoid, humanoidRootPart, blueprint, nil)

	self._lifetimeOverrides:Set(humanoid, "AutomaticScalingEnabled", false)
	self._lifetimeOverrides:Set(humanoid, "BreakJointsOnDeath", false)
	self._jointRig:Prepare()
	self:_setAttributes(false)

	self._janitor:Add(
		ragdollOwner:GetAttributeChangedSignal(RAGDOLLED_ATTRIBUTE):Connect(function()
			self:_onAttributeChanged()
		end),
		"Disconnect"
	)

	return self
end

function Ragdoll.fromServer(
	ragdollOwner: Model,
	humanoid: Humanoid,
	humanoidRootPart: BasePart,
	blueprint: Types.Blueprint?,
	remote: RemoteEvent
): Ragdoll
	local self = construct(ragdollOwner, humanoid, humanoidRootPart, blueprint, remote)

	self._janitor:Add(
		ragdollOwner:GetAttributeChangedSignal(SERVER_STATE_ATTRIBUTE):Connect(function()
			self:_onServerStateChanged()
		end),
		"Disconnect"
	)

	self._janitor:Add(
		ragdollOwner:GetAttributeChangedSignal(RAGDOLLED_ATTRIBUTE):Connect(function()
			self:_correctAttribute()
		end),
		"Disconnect"
	)

	return self
end

--[=[
	Returns whether the ragdoll is active.

	@method IsRagdolled
	@within Ragdoll
	@return boolean
]=]
function Ragdoll.IsRagdolled(self: Ragdoll): boolean
	return self._isRagdolled
end

--[=[
	Activates the ragdoll.

	@method ActivateRagdoll
	@within Ragdoll
]=]
function Ragdoll.ActivateRagdoll(self: Ragdoll)
	if self._isDestroyed then
		return
	end

	if self:_isReplica() then
		self:_request("Activate")
		return
	end

	self:_start()
end

--[=[
	Ragdolls until the character comes to rest. Dead characters are anchored instead of recovering.

	@method CollapseRagdoll
	@within Ragdoll
]=]
function Ragdoll.CollapseRagdoll(self: Ragdoll)
	if self._isDestroyed then
		return
	end

	if self:_isReplica() then
		self:_request("Collapse")
		return
	end

	if self._isCollapsed then
		return
	end

	self._isCollapsed = true
	self._collapseId += 1

	local collapseId = self._collapseId
	self:_start()

	task.spawn(function()
		self:_waitUntilSettled(collapseId)
	end)
end

--[=[
	Recovers the character.

	@method DeactivateRagdoll
	@within Ragdoll
]=]
function Ragdoll.DeactivateRagdoll(self: Ragdoll)
	if self._isDestroyed then
		return
	end

	if self:_isReplica() then
		self:_request("Deactivate")
		return
	end

	self:_stop()
end

--[=[
	Recovers the character and removes everything that was added to it.

	@method Destroy
	@within Ragdoll
]=]
function Ragdoll.Destroy(self: Ragdoll)
	if self._isDestroyed then
		return
	end

	self._isDestroyed = true
	self.Destroying:Fire()
	self:_stop()
	self._lifetimeOverrides:Restore()

	if not self:_isReplica() then
		self:_setAttributes(nil)
	end

	self._janitor:Destroy()
end

function Ragdoll._isReplica(self: Ragdoll): boolean
	return self._remote ~= nil
end

function Ragdoll._isLocal(self: Ragdoll): boolean
	local localPlayer = Players.LocalPlayer :: Player?
	return localPlayer ~= nil and localPlayer.Character == self.RagdollOwner
end

function Ragdoll._isRagdolledOnServer(self: Ragdoll): boolean
	return self.RagdollOwner:GetAttribute(SERVER_STATE_ATTRIBUTE) and true or false
end

function Ragdoll._onAttributeChanged(self: Ragdoll)
	if not self._isDestroyed then
		self:_synchronize(self.RagdollOwner:GetAttribute(RAGDOLLED_ATTRIBUTE) and true or false)
	end
end

function Ragdoll._onServerStateChanged(self: Ragdoll)
	if not self._isDestroyed and self._answeredRequestId == self._requestId then
		self:_synchronize(self:_isRagdolledOnServer())
	end
end

function Ragdoll._correctAttribute(self: Ragdoll)
	if not self._isDestroyed then
		self.RagdollOwner:SetAttribute(RAGDOLLED_ATTRIBUTE, self._isRagdolled)
	end
end

function Ragdoll._setAttributes(self: Ragdoll, isRagdolled: boolean?)
	if not self:_isReplica() then
		self.RagdollOwner:SetAttribute(SERVER_STATE_ATTRIBUTE, isRagdolled)
	end

	self.RagdollOwner:SetAttribute(RAGDOLLED_ATTRIBUTE, isRagdolled)
end

function Ragdoll._request(self: Ragdoll, action: RagdollAction)
	local remote = self._remote
	if not remote or not self:_isLocal() then
		warn(`[{script.Name}] {self.RagdollOwner:GetFullName()} can only be ragdolled by the server`)
		return
	end

	if action == "Deactivate" then
		if not self._isRagdolled or self:_isDead() then
			return
		end
	else
		if self._isRagdolled and (action == "Activate" or self._isCollapsed) then
			return
		end

		self._isCollapsed = action == "Collapse"
	end

	self._requestId += 1
	remote:FireServer(self._requestId, action)

	if action == "Deactivate" then
		self:_stop()
	else
		self:_start()
	end
end

function Ragdoll._onServerReply(self: Ragdoll, requestId: number, isRagdolled: boolean)
	if requestId == self._requestId then
		self._answeredRequestId = requestId
		self:_synchronize(isRagdolled)
	end
end

function Ragdoll._synchronize(self: Ragdoll, isRagdolled: boolean)
	if isRagdolled then
		self:_start()
	else
		self:_stop()
	end
end

function Ragdoll._start(self: Ragdoll)
	if self._isRagdolled then
		return
	end

	self._isRagdolled = true

	self:_setAttributes(true)

	local humanoid = self.Humanoid
	self._ragdollOverrides:Set(humanoid, "RequiresNeck", false)
	self._ragdollOverrides:Set(humanoid, "WalkSpeed", 0)
	self._ragdollOverrides:Set(humanoid, "AutoRotate", false)

	if not self:_isDead() then
		humanoid:ChangeState(Enum.HumanoidStateType.FallingDown)
	end

	self:_releaseBody()

	self._janitor:Add(
		self.RagdollOwner.DescendantAdded:Connect(function(descendant: Instance)
			if JointRig.IsJointDriver(descendant) then
				self:_queueJointRefresh()
			end
		end),
		"Disconnect",
		"JointWatcher"
	)

	self.RagdollStarted:Fire()
end

function Ragdoll._stop(self: Ragdoll)
	if not self._isRagdolled then
		return
	end

	self._isRagdolled = false
	self._isCollapsed = false
	self._collapseId += 1
	self._janitor:Remove("JointWatcher")

	if not self:_isDead() then
		self.Humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end

	self._frozenOverrides:Restore()
	self._ragdollOverrides:Restore()

	if not self._isDestroyed or not self:_isReplica() then
		self:_setAttributes(false)
	end

	self.RagdollEnded:Fire()
end

function Ragdoll._releaseBody(self: Ragdoll)
	local overrides = self._ragdollOverrides

	overrides:Set(self.HumanoidRootPart, "CanCollide", false)
	overrides:Set(self.HumanoidRootPart, "CustomPhysicalProperties", ROOT_PART_PHYSICAL_PROPERTIES)

	for _, child in self.RagdollOwner:GetChildren() do
		if child:IsA("Accessory") then
			local handle = child:FindFirstChild("Handle")

			if handle and handle:IsA("BasePart") then
				overrides:Set(handle, "CanCollide", false)
				overrides:Set(handle, "CanTouch", false)
				overrides:Set(handle, "Massless", true)
			end
		elseif child:IsA("BasePart") and child ~= self.HumanoidRootPart then
			overrides:Set(child, "CanCollide", true)
			overrides:Set(child, "CustomPhysicalProperties", LIMB_PHYSICAL_PROPERTIES)
		end
	end

	if not self:_isReplica() then
		self._jointRig:Prepare()
	end

	self._jointRig:Release(overrides)
end

function Ragdoll._queueJointRefresh(self: Ragdoll)
	if self._isJointRefreshQueued then
		return
	end

	self._isJointRefreshQueued = true

	task.defer(function()
		self._isJointRefreshQueued = false

		if self._isRagdolled then
			self:_releaseBody()
		end
	end)
end

function Ragdoll._waitUntilSettled(self: Ragdoll, collapseId: number)
	local lastPosition: Vector3? = nil

	while self._collapseId == collapseId do
		local position = self.HumanoidRootPart.Position
		if lastPosition and (position - lastPosition).Magnitude < SETTLE_DISTANCE then
			break
		end

		lastPosition = position
		task.wait(SETTLE_INTERVAL)
	end

	if self._collapseId ~= collapseId then
		return
	end

	self._isCollapsed = false

	if self:_isDead() then
		self:_freeze()
	else
		self:_stop()
	end
end

function Ragdoll._freeze(self: Ragdoll)
	self._frozenOverrides:Set(self.HumanoidRootPart, "Anchored", true)

	for _, child in self.RagdollOwner:GetChildren() do
		if child:IsA("BasePart") then
			self._frozenOverrides:Set(child, "Anchored", true)
		end
	end
end

function Ragdoll._isDead(self: Ragdoll): boolean
	return self.Humanoid.Health <= 0 or self.Humanoid:GetState() == Enum.HumanoidStateType.Dead
end

function Ragdoll._onStateChanged(self: Ragdoll, oldState: Enum.HumanoidStateType, newState: Enum.HumanoidStateType)
	if oldState == Enum.HumanoidStateType.Dead then
		self._frozenOverrides:Restore()
	end

	if not self._isRagdolled then
		return
	end

	if newState == Enum.HumanoidStateType.FallingDown then
		self.Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	elseif not ACCEPTABLE_RAGDOLL_STATES[newState] then
		self.Humanoid:ChangeState(Enum.HumanoidStateType.FallingDown)
	end
end

return Ragdoll
