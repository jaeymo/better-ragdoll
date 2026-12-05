---
sidebar_position: 2
---

# Installation

Better Ragdoll depends on [Janitor](https://github.com/howmanysmall/Janitor) and [Signal](https://sleitnick.github.io/RbxUtil/api/Signal/). Wally handles those for you. The other methods include them in the same `Packages` folder.

### Method #1 - Wally

1. Set up [Wally](https://wally.run/) with `wally init`.
2. Add `jaeymo/better-ragdoll` as a dependency.

```toml
[dependencies]
BetterRagdoll = "jaeymo/better-ragdoll@0.2.0"
```

3. Run `wally install`.

### Method #2 - Manual

1. Grab the `.rbxm` for the version you want from the [`.rbxms`](https://github.com/jaeymo/better-ragdoll/tree/main/.rbxms) folder.
2. Drag it into `ReplicatedStorage`. It comes as a `Packages` folder containing `BetterRagdoll`, `Janitor` and `Signal`.

If you already have a `Packages` folder, move its contents into yours. `BetterRagdoll` needs `Janitor` and `Signal` to stay next to it.

### Method #3 - HttpService

Paste this into the command bar in Studio and run it. It pulls the latest source from GitHub into `ReplicatedStorage.Packages`, replacing any existing `BetterRagdoll` and keeping your `Janitor` and `Signal` if you already have them.

```lua
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SOURCES = {
	{ Name = "BetterRagdoll", Repo = "jaeymo/better-ragdoll", Path = "src" },
	{ Name = "Janitor", Repo = "howmanysmall/Janitor", Path = "src" },
	{ Name = "Signal", Repo = "Sleitnick/RbxUtil", Path = "modules/signal" },
}

local function get(url: string): string
	local response = HttpService:RequestAsync({ Url = url, Method = "GET" })
	assert(response.Success, `{response.StatusCode} {response.StatusMessage} ({url})`)
	return response.Body
end

local function isIgnored(name: string): boolean
	return name == "__tests__" or name == "jest.config.luau" or string.match(name, "%.test%.luau?$") ~= nil
end

local function build(repo: string, path: string, name: string): Instance
	local entries = HttpService:JSONDecode(get(`https://api.github.com/repos/{repo}/contents/{path}`))
	local root: Instance? = nil
	local children = {}

	for _, entry in entries do
		if isIgnored(entry.name) then
			continue
		end

		if entry.type == "dir" then
			table.insert(children, build(repo, entry.path, entry.name))
			continue
		end

		local moduleName = string.match(entry.name, "^(.-)%.luau?$")
		if not moduleName then
			continue
		end

		local module = Instance.new("ModuleScript")
		module.Name = moduleName
		module.Source = get(entry.download_url)

		if moduleName == "init" then
			root = module
		else
			table.insert(children, module)
		end
	end

	local container = root or Instance.new("Folder")
	container.Name = name

	for _, child in children do
		child.Parent = container
	end

	return container
end

local wasHttpEnabled = HttpService.HttpEnabled
HttpService.HttpEnabled = true

local ok, err = pcall(function()
	local packages = ReplicatedStorage:FindFirstChild("Packages")
	if not packages then
		packages = Instance.new("Folder")
		packages.Name = "Packages"
		packages.Parent = ReplicatedStorage
	end

	for _, source in SOURCES do
		local existing = packages:FindFirstChild(source.Name)
		if existing and source.Name ~= "BetterRagdoll" then
			continue
		end

		local module = build(source.Repo, source.Path, source.Name)
		if existing then
			existing:Destroy()
		end
		module.Parent = packages
	end
end)

HttpService.HttpEnabled = wasHttpEnabled

if ok then
	print("Installed BetterRagdoll")
else
	warn(`Failed to install BetterRagdoll: {err}`)
end
```

## Requiring

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BetterRagdoll = require(ReplicatedStorage.Packages.BetterRagdoll)
```

Require it once on the server and once on the client, even if you only plan on using it from one side.

## Next

Check out the [examples](/docs/Examples) or the [API reference](/api/BetterRagdoll).
