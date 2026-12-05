<div align="center">

# Better Ragdoll

### A ragdoll system for R6 and R15, with or without AJU

<p>
  <a href="https://wally.run/package/jaeymo/better-ragdoll"><img alt="Wally" src="https://img.shields.io/badge/wally-jaeymo%2Fbetter--ragdoll-orange?style=for-the-badge&logo=roblox&logoColor=white" /></a>
  <a href="https://jaeymo.github.io/better-ragdoll/"><img alt="Docs" src="https://img.shields.io/badge/docs-moonwave-blueviolet?style=for-the-badge" /></a>
  <a href="https://opensource.org/licenses/MIT"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge" /></a>
  <a href="https://luau.org/"><img alt="Luau" src="https://img.shields.io/badge/Luau-strict-00A2FF?style=for-the-badge" /></a>
</p>

<p>
  <img alt="Version" src="https://img.shields.io/badge/version-0.2.0-blue?style=flat-square" />
  <a href="https://github.com/jaeymo/better-ragdoll/stargazers"><img alt="Stars" src="https://img.shields.io/github/stars/jaeymo/better-ragdoll?style=flat-square&color=gold" /></a>
  <a href="https://github.com/jaeymo/better-ragdoll/issues"><img alt="Issues" src="https://img.shields.io/github/issues/jaeymo/better-ragdoll?style=flat-square" /></a>
  <a href="https://github.com/jaeymo/better-ragdoll/commits/main"><img alt="Last commit" src="https://img.shields.io/github/last-commit/jaeymo/better-ragdoll?style=flat-square" /></a>
</p>

[**Docs**](https://jaeymo.github.io/better-ragdoll/) · [**Installation**](https://jaeymo.github.io/better-ragdoll/docs/installation) · [**Examples**](https://jaeymo.github.io/better-ragdoll/docs/examples) · [**API**](https://jaeymo.github.io/better-ragdoll/api/BetterRagdoll)

</div>

---

A ragdoll system for R6 and R15 characters. Supports both traditional `Motor6D` joints and the `AnimationConstraint` joints introduced with Roblox's Avatar Joint Upgrade (AJU).
Works with standard characters, NPCs, and custom rigs, regardless of whether AJU is enabled. Written in strictly typed Luau.

## Setup
```toml
[dependencies]
BetterRagdoll = "jaeymo/better-ragdoll@0.2.0"
```

Require the package once on the server and once on the client. Player characters are automatically set up after their appearance loads and ragdoll when they die.

```luau
local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)
```

## Usage

```luau
-- Server: any character
BetterRagdoll:ActivateRagdoll(character)
BetterRagdoll:DeactivateRagdoll(character)

-- Client: local player's character
BetterRagdoll:ActivateLocalRagdoll()
BetterRagdoll:DeactivateLocalRagdoll()

-- Ragdoll until the character comes to rest
BetterRagdoll:CollapseRagdoll(character)

-- Manually set up NPCs and custom characters
BetterRagdoll:AddRagdoll(npc)
```

### API

| Method | Description |
| --- | --- |
| `AddRagdoll(model, blueprint?)` | Sets up a character and returns its `Ragdoll`, or `nil` if it cannot ragdoll. |
| `RemoveRagdoll(model)` | Recovers the character and removes everything that was added to it. |
| `GetRagdoll(model)`, `GetRagdollFromPlayer(player)`, `GetLocalRagdoll()` | Returns the corresponding `Ragdoll`, if one exists. |
| `ActivateRagdoll(model)`, `ActivateLocalRagdoll()` | Activates ragdoll. |
| `CollapseRagdoll(model)`, `CollapseLocalRagdoll()` | Ragdolls until the character comes to rest. Dead characters are anchored instead of recovering. |
| `DeactivateRagdoll(model)`, `DeactivateLocalRagdoll()` | Recovers the character. |
| `AddBlueprint(blueprint)` | Registers a custom blueprint. |

The signals `RagdollActivated`, `RagdollDeactivated`, `LocalRagdollActivated` and `LocalRagdollDeactivated` all pass the affected `Ragdoll`.

Each `Ragdoll` exposes the methods `ActivateRagdoll`, `CollapseRagdoll`, `DeactivateRagdoll`, `IsRagdolled` and `Destroy`, along with the signals `RagdollStarted`, `RagdollEnded` and `Destroying`.

### Ragdolled Attribute
- Characters have a `Ragdolled` attribute.
- Setting it on the server activates or deactivates ragdoll. The local player's character also updates this attribute immediately on its own client.
- On the client, use the provided methods instead of setting the attribute, otherwise there might be replication issues

### Client Limitations
- A client can only control its own character and models that exist exclusively on that client.
- A player can end their own ragdoll from the client, even if it was started by the server.

## Blueprints
- Blueprints let you customize joint limits, collisions, and attachment offsets for specific characters.

```luau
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
Blueprints apply to all supported joint types. Limits are relative to the `C0` and `C1` of a `Motor6D`, or the attachments of an `AnimationConstraint`.

## Good to Know
- `Humanoid.BreakJointsOnDeath` and `Humanoid.AutomaticScalingEnabled` are disabled while a character has a ragdoll.
- On AJU characters, the joint between the `HumanoidRootPart` and `LowerTorso` remains attached while ragdolled.

## Credits
Based on [ragdoll-system](https://wally.run/package/dancodesrbx/ragdoll-system) by DanCodes and Leostormer, which builds upon [Ragdoll Solution](https://devforum.roblox.com/t/ragdoll-solution-r15customizable-ragdolls-for-use-with-layered-clothing/1738685) by Rookstun.