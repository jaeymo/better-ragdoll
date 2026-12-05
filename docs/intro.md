---
sidebar_position: 1
---

# Getting Started

Better Ragdoll is a ragdoll system for R6 and R15 characters. It works with both `Motor6D` joints and the `AnimationConstraint` joints from Roblox's Avatar Joint Upgrade (AJU), so it doesn't matter whether AJU is enabled.

It's written in `--!strict` Luau and fully typed, so you get autocomplete and type checking for everything, including the `Ragdoll`, `Blueprint`, `Signal<T...>` and `Connection` types it exports.

- [Installation](/docs/installation)
- [Examples](/docs/Examples)
- [**API Docs**](/api/BetterRagdoll)

## Basics

Require the package once on the server and once on the client. Player characters are set up automatically after their appearance loads, and they ragdoll when they die.

```lua
local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)

-- Server: any character
BetterRagdoll:ActivateRagdoll(character)
BetterRagdoll:DeactivateRagdoll(character)

-- Client: local player's character
BetterRagdoll:ActivateLocalRagdoll()
BetterRagdoll:DeactivateLocalRagdoll()
```

NPCs and custom characters need to be set up manually with [`AddRagdoll`](/api/BetterRagdoll#AddRagdoll).
