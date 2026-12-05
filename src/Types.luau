--!strict
export type SocketDefinition = {
	MaxFrictionTorque: number,
	UpperAngle: number,
	TwistLowerAngle: number,
	TwistUpperAngle: number,
}

export type JointFrames = {
	C0: CFrame,
	C1: CFrame,
}

export type LimbPair = {
	Limb0: string,
	Limb1: string,
}

export type Blueprint = {
	Name: string,
	Sockets: { [string]: SocketDefinition },
	CFrameOverrides: { [string]: JointFrames }?,
	NoCollisionPairs: { LimbPair }?,

	DoesSatisfyRequirements: (ragdollOwner: Model) -> boolean,
}

return {}
