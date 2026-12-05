--!strict
local PropertyOverrides = require(script.Parent.PropertyOverrides)
local Types = require(script.Parent.Types)

type Blueprint = Types.Blueprint

type PropertyOverrides = PropertyOverrides.PropertyOverrides

type JointDriver = Motor6D | AnimationConstraint

type Joint = {
	Driver: JointDriver,
	Part0: BasePart,
	Part1: BasePart,
	Sockets: { BallSocketConstraint },
}

type AttachmentPair = {
	Attachment0: Attachment,
	Attachment1: Attachment,
}

type JointRigData = {
	_ragdollOwner: Model,
	_rootPart: BasePart,
	_blueprint: Blueprint?,
	_folder: Folder?,
	_frames: { [BasePart]: AttachmentPair },
}

local CONSTRAINTS_FOLDER_NAME = "RagdollConstraints"

local JointRig = {}
JointRig.__index = JointRig

export type JointRig = typeof(setmetatable({} :: JointRigData, JointRig))

function JointRig.new(ragdollOwner: Model, rootPart: BasePart, blueprint: Blueprint?): JointRig
	return setmetatable(
		{
			_ragdollOwner = ragdollOwner,
			_rootPart = rootPart,
			_blueprint = blueprint,
			_folder = nil,
			_frames = {},
		} :: JointRigData,
		JointRig
	)
end

function JointRig.IsJointDriver(instance: Instance): boolean
	return instance:IsA("Motor6D") or instance:IsA("AnimationConstraint")
end

function JointRig.Prepare(self: JointRig)
	local folder = self:_getOrCreateFolder()
	local joints = self:_getJoints()
	local usedSockets: { [Instance]: boolean } = {}

	for _, joint in joints do
		self:_prepareFrames(joint)

		local hasNativeSocket = false
		for _, socket in joint.Sockets do
			if socket.Parent ~= folder then
				hasNativeSocket = true
				break
			end
		end

		if hasNativeSocket or self:_isRigidRootJoint(joint) then
			continue
		end

		for _, socket in joint.Sockets do
			usedSockets[socket] = true
		end

		if #joint.Sockets == 0 then
			local socket = self:_createSocket(joint, folder)
			if socket then
				usedSockets[socket] = true
			end
		end
	end

	for _, child in folder:GetChildren() do
		if child:IsA("BallSocketConstraint") and not usedSockets[child] then
			child:Destroy()
		end
	end

	self:_prepareNoCollisionConstraints(joints, folder)
end

function JointRig.Release(self: JointRig, overrides: PropertyOverrides)
	local folder = self:_getFolder()
	if folder then
		for _, child in folder:GetChildren() do
			if child:IsA("NoCollisionConstraint") then
				overrides:Set(child, "Enabled", true)
			end
		end
	end

	for _, joint in self:_getJoints() do
		if #joint.Sockets == 0 then
			continue
		end

		for _, socket in joint.Sockets do
			self:_configureSocket(joint, socket, overrides)
			overrides:Set(socket, "Enabled", true)
		end

		overrides:Set(joint.Driver, "Enabled", false)
	end
end

function JointRig.Destroy(self: JointRig)
	for _, frames in self._frames do
		frames.Attachment0:Destroy()
		frames.Attachment1:Destroy()
	end

	table.clear(self._frames)

	if self._folder then
		self._folder:Destroy()
		self._folder = nil
	end
end

function JointRig._getFolder(self: JointRig): Folder?
	return self._folder or self._ragdollOwner:FindFirstChild(CONSTRAINTS_FOLDER_NAME) :: Folder?
end

function JointRig._getOrCreateFolder(self: JointRig): Folder
	if self._folder then
		return self._folder
	end

	local folder = Instance.new("Folder")
	folder.Name = CONSTRAINTS_FOLDER_NAME
	folder.Parent = self._ragdollOwner
	self._folder = folder

	return folder
end

function JointRig._isBodyPart(self: JointRig, instance: Instance?): boolean
	return instance ~= nil
		and instance:IsA("BasePart")
		and instance:IsDescendantOf(self._ragdollOwner)
		and instance:FindFirstAncestorWhichIsA("Accoutrement") == nil
		and instance:FindFirstAncestorWhichIsA("BackpackItem") == nil
end

function JointRig._getDriverParts(self: JointRig, driver: JointDriver): (BasePart?, BasePart?)
	local part0: Instance?, part1: Instance?

	if driver:IsA("AnimationConstraint") then
		part0 = driver.Attachment0 and driver.Attachment0.Parent
		part1 = driver.Attachment1 and driver.Attachment1.Parent
	else
		part0 = (driver :: Motor6D).Part0
		part1 = (driver :: Motor6D).Part1
	end

	if not self:_isBodyPart(part0) or not self:_isBodyPart(part1) then
		return nil, nil
	end

	return part0 :: BasePart, part1 :: BasePart
end

function JointRig._getJoints(self: JointRig): { Joint }
	local joints: { Joint } = {}
	local sockets: { BallSocketConstraint } = {}

	for _, descendant in self._ragdollOwner:GetDescendants() do
		if descendant:IsA("BallSocketConstraint") then
			table.insert(sockets, descendant)
		elseif descendant:IsA("Motor6D") or descendant:IsA("AnimationConstraint") then
			local part0, part1 = self:_getDriverParts(descendant)

			if part0 and part1 then
				local joint: Joint = { Driver = descendant, Part0 = part0, Part1 = part1, Sockets = {} }
				table.insert(joints, joint)
			end
		end
	end

	for _, socket in sockets do
		local part0 = socket.Attachment0 and socket.Attachment0.Parent
		local part1 = socket.Attachment1 and socket.Attachment1.Parent

		for _, joint in joints do
			if (part0 == joint.Part0 and part1 == joint.Part1) or (part0 == joint.Part1 and part1 == joint.Part0) then
				table.insert(joint.Sockets, socket)
			end
		end
	end

	return joints
end

function JointRig._isRigidRootJoint(self: JointRig, joint: Joint): boolean
	return joint.Driver:IsA("AnimationConstraint") and (joint.Part0 == self._rootPart or joint.Part1 == self._rootPart)
end

function JointRig._getFrames(self: JointRig, joint: Joint): (Attachment?, Attachment?)
	local frames = self._frames[joint.Part1]
	if frames then
		return frames.Attachment0, frames.Attachment1
	end

	if joint.Driver:IsA("AnimationConstraint") then
		return joint.Driver.Attachment0, joint.Driver.Attachment1
	end

	return nil, nil
end

function JointRig._prepareFrames(self: JointRig, joint: Joint)
	local blueprint = self._blueprint
	local override = blueprint and blueprint.CFrameOverrides and blueprint.CFrameOverrides[joint.Part1.Name]
	local c0: CFrame, c1: CFrame

	if override then
		c0, c1 = override.C0, override.C1
	elseif joint.Driver:IsA("Motor6D") then
		c0, c1 = joint.Driver.C0, joint.Driver.C1
	else
		return
	end

	local frames = self._frames[joint.Part1] :: AttachmentPair?

	if frames and (frames.Attachment0.Parent ~= joint.Part0 or frames.Attachment1.Parent ~= joint.Part1) then
		frames.Attachment0:Destroy()
		frames.Attachment1:Destroy()
		frames = nil
	end

	if frames then
		frames.Attachment0.CFrame = c0
		frames.Attachment1.CFrame = c1
		return
	end

	local attachment0 = Instance.new("Attachment")
	attachment0.Name = `{joint.Part1.Name}RagdollFrame`
	attachment0.CFrame = c0
	attachment0.Parent = joint.Part0

	local attachment1 = Instance.new("Attachment")
	attachment1.Name = `{joint.Part1.Name}RagdollFrame`
	attachment1.CFrame = c1
	attachment1.Parent = joint.Part1

	self._frames[joint.Part1] = { Attachment0 = attachment0, Attachment1 = attachment1 }
end

function JointRig._createSocket(self: JointRig, joint: Joint, folder: Folder): BallSocketConstraint?
	local attachment0, attachment1 = self:_getFrames(joint)
	if not attachment0 or not attachment1 then
		return nil
	end

	local socket = Instance.new("BallSocketConstraint")
	socket.Name = joint.Part1.Name
	socket.Enabled = false
	socket.Attachment0 = attachment0
	socket.Attachment1 = attachment1
	socket.LimitsEnabled = true
	socket.TwistLimitsEnabled = true

	local definition = self._blueprint and self._blueprint.Sockets[joint.Part1.Name]
	if definition then
		socket.MaxFrictionTorque = definition.MaxFrictionTorque
		socket.UpperAngle = definition.UpperAngle
		socket.TwistLowerAngle = definition.TwistLowerAngle
		socket.TwistUpperAngle = definition.TwistUpperAngle
	end

	socket.Parent = folder

	return socket
end

function JointRig._configureSocket(
	self: JointRig,
	joint: Joint,
	socket: BallSocketConstraint,
	overrides: PropertyOverrides
)
	local definition = self._blueprint and self._blueprint.Sockets[joint.Part1.Name]
	local attachment0, attachment1 = self:_getFrames(joint)

	if not definition or not attachment0 or not attachment1 then
		return
	end

	overrides:Set(socket, "Attachment0", attachment0)
	overrides:Set(socket, "Attachment1", attachment1)
	overrides:Set(socket, "LimitsEnabled", true)
	overrides:Set(socket, "TwistLimitsEnabled", true)
	overrides:Set(socket, "MaxFrictionTorque", definition.MaxFrictionTorque)
	overrides:Set(socket, "UpperAngle", definition.UpperAngle)
	overrides:Set(socket, "TwistLowerAngle", definition.TwistLowerAngle)
	overrides:Set(socket, "TwistUpperAngle", definition.TwistUpperAngle)
end

function JointRig._prepareNoCollisionConstraints(self: JointRig, joints: { Joint }, folder: Folder)
	local connected: { [BasePart]: { [BasePart]: boolean } } = {}

	local function connect(part0: BasePart, part1: BasePart): boolean
		connected[part0] = connected[part0] or {}
		connected[part1] = connected[part1] or {}

		if connected[part0][part1] then
			return false
		end

		connected[part0][part1] = true
		connected[part1][part0] = true

		return true
	end

	for _, descendant in self._ragdollOwner:GetDescendants() do
		if not descendant:IsA("NoCollisionConstraint") then
			continue
		end

		local part0, part1 = descendant.Part0 :: BasePart?, descendant.Part1 :: BasePart?
		local isOwned = descendant.Parent == folder

		if self:_isBodyPart(part0) and self:_isBodyPart(part1) then
			if isOwned or descendant.Enabled then
				connect(part0 :: BasePart, part1 :: BasePart)
			end
		elseif isOwned then
			descendant:Destroy()
		end
	end

	local function create(part0: BasePart, part1: BasePart)
		if not connect(part0, part1) then
			return
		end

		local noCollisionConstraint = Instance.new("NoCollisionConstraint")
		noCollisionConstraint.Name = `{part0.Name}-{part1.Name}`
		noCollisionConstraint.Enabled = false
		noCollisionConstraint.Part0 = part0
		noCollisionConstraint.Part1 = part1
		noCollisionConstraint.Parent = folder
	end

	for _, joint in joints do
		create(joint.Part0, joint.Part1)
	end

	local blueprint = self._blueprint
	if not blueprint or not blueprint.NoCollisionPairs then
		return
	end

	for _, pair in blueprint.NoCollisionPairs do
		local limb0 = self._ragdollOwner:FindFirstChild(pair.Limb0)
		local limb1 = self._ragdollOwner:FindFirstChild(pair.Limb1)

		if limb0 and limb0:IsA("BasePart") and limb1 and limb1:IsA("BasePart") then
			create(limb0, limb1)
		end
	end
end

return JointRig
