--!strict
local Types = require(script.Parent.Parent.Types)

local HEAD_SETTINGS = { MaxFrictionTorque = 150, UpperAngle = 45, TwistLowerAngle = -30, TwistUpperAngle = 30 }

local UPPER_TORSO_SETTINGS = { MaxFrictionTorque = 50, UpperAngle = 20, TwistLowerAngle = -10, TwistUpperAngle = 30 }

local LOWER_TORSO_SETTINGS = { MaxFrictionTorque = 50, UpperAngle = 20, TwistLowerAngle = 0, TwistUpperAngle = 30 }

local UPPER_ARM_SOCKET_SETTINGS =
	{ MaxFrictionTorque = 150, UpperAngle = 50, TwistLowerAngle = -70, TwistUpperAngle = 160 }

local LOWER_ARM_SOCKET_SETTINGS =
	{ MaxFrictionTorque = 150, UpperAngle = 0, TwistLowerAngle = -5, TwistUpperAngle = 95 }

local UPPER_LEG_SOCKET_SETTINGS =
	{ MaxFrictionTorque = 150, UpperAngle = 40, TwistLowerAngle = -45, TwistUpperAngle = 45 }

local LOWER_LEG_SOCKET_SETTINGS =
	{ MaxFrictionTorque = 150, UpperAngle = 0, TwistLowerAngle = -80, TwistUpperAngle = 5 }

local HANDS_FEET_SOCKET_SETTINGS =
	{ MaxFrictionTorque = 50, UpperAngle = 10, TwistLowerAngle = -45, TwistUpperAngle = 5 }

local R15RagdollBlueprint: Types.Blueprint = {
	Name = "R15",

	Sockets = {
		Head = HEAD_SETTINGS,
		UpperTorso = UPPER_TORSO_SETTINGS,
		LowerTorso = LOWER_TORSO_SETTINGS,

		RightUpperArm = UPPER_ARM_SOCKET_SETTINGS,
		LeftUpperArm = UPPER_ARM_SOCKET_SETTINGS,

		RightLowerArm = LOWER_ARM_SOCKET_SETTINGS,
		LeftLowerArm = LOWER_ARM_SOCKET_SETTINGS,

		RightUpperLeg = UPPER_LEG_SOCKET_SETTINGS,
		LeftUpperLeg = UPPER_LEG_SOCKET_SETTINGS,

		RightLowerLeg = LOWER_LEG_SOCKET_SETTINGS,
		LeftLowerLeg = LOWER_LEG_SOCKET_SETTINGS,

		RightHand = HANDS_FEET_SOCKET_SETTINGS,
		LeftHand = HANDS_FEET_SOCKET_SETTINGS,
		RightFoot = HANDS_FEET_SOCKET_SETTINGS,
		LeftFoot = HANDS_FEET_SOCKET_SETTINGS,
	},

	NoCollisionPairs = {
		{ Limb0 = "RightFoot", Limb1 = "RightUpperLeg" },
		{ Limb0 = "RightUpperLeg", Limb1 = "UpperTorso" },
		{ Limb0 = "RightLowerLeg", Limb1 = "UpperTorso" },
		{ Limb0 = "LeftFoot", Limb1 = "LeftUpperLeg" },
		{ Limb0 = "LeftUpperLeg", Limb1 = "UpperTorso" },
		{ Limb0 = "LeftLowerLeg", Limb1 = "UpperTorso" },
		{ Limb0 = "LeftHand", Limb1 = "LeftUpperArm" },
		{ Limb0 = "RightHand", Limb1 = "RightUpperArm" },
	},

	DoesSatisfyRequirements = function(ragdollOwner: Model): boolean
		local humanoid = ragdollOwner:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.RigType == Enum.HumanoidRigType.R15
	end,
}

return R15RagdollBlueprint
