--!strict
local Types = require(script.Parent.Parent.Types)

local HEAD_SETTINGS = { MaxFrictionTorque = 150, UpperAngle = 45, TwistLowerAngle = -30, TwistUpperAngle = 30 }
local TORSO_SETTINGS = { MaxFrictionTorque = 50, UpperAngle = 20, TwistLowerAngle = 0, TwistUpperAngle = 30 }
local ARM_SOCKET_SETTINGS = { MaxFrictionTorque = 150, UpperAngle = 50, TwistLowerAngle = -70, TwistUpperAngle = 160 }
local LEG_SOCKET_SETTINGS = { MaxFrictionTorque = 150, UpperAngle = 40, TwistLowerAngle = -60, TwistUpperAngle = 80 }
local RIGHT_SHOULDER_ATTACHMENT_CFRAME0 = CFrame.new(1, 0.763, 0)
local RIGHT_SHOULDER_ATTACHMENT_CFRAME1 = CFrame.new(-0.5, 0.763, 0)
local LEFT_SHOULDER_ATTACHMENT_CFRAME0 = CFrame.new(-1, 0.763, 0)
local LEFT_SHOULDER_ATTACHMENT_CFRAME1 = CFrame.new(0.5, 0.763, 0)
local RIGHT_HIP_ATTACHMENT_CFRAME0 = CFrame.new(0.5, -1, 0)
local LEFT_HIP_ATTACHMENT_CFRAME0 = CFrame.new(-0.5, -1, 0)
local HIP_ATTACHMENT_CFRAME1 = CFrame.new(0, 1, 0)

local R6RagdollBlueprint: Types.Blueprint = {
	Name = "R6",

	Sockets = {
		Head = HEAD_SETTINGS,
		Torso = TORSO_SETTINGS,
		["Right Arm"] = ARM_SOCKET_SETTINGS,
		["Left Arm"] = ARM_SOCKET_SETTINGS,
		["Right Leg"] = LEG_SOCKET_SETTINGS,
		["Left Leg"] = LEG_SOCKET_SETTINGS,
	},

	CFrameOverrides = {
		["Right Arm"] = { C0 = RIGHT_SHOULDER_ATTACHMENT_CFRAME0, C1 = RIGHT_SHOULDER_ATTACHMENT_CFRAME1 },
		["Left Arm"] = { C0 = LEFT_SHOULDER_ATTACHMENT_CFRAME0, C1 = LEFT_SHOULDER_ATTACHMENT_CFRAME1 },
		["Right Leg"] = { C0 = RIGHT_HIP_ATTACHMENT_CFRAME0, C1 = HIP_ATTACHMENT_CFRAME1 },
		["Left Leg"] = { C0 = LEFT_HIP_ATTACHMENT_CFRAME0, C1 = HIP_ATTACHMENT_CFRAME1 },
	},

	DoesSatisfyRequirements = function(ragdollOwner: Model): boolean
		local humanoid = ragdollOwner:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.RigType == Enum.HumanoidRigType.R6
	end,
}

return R6RagdollBlueprint
