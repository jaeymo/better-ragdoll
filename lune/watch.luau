local process = (require :: any)("@lune/process")
local project = "dev.project.json"

print(`=== [Better Ragdoll] Sourcemap Watch ===`)
print(`> rojo sourcemap --include-non-scripts --watch {project} --output sourcemap.json`)
print("")

local result = process.exec("rojo", {
	"sourcemap",
	"--include-non-scripts",
	"--watch",
	project,
	"--output",
	"sourcemap.json",
}, {
	stdio = {
		stdout = "inherit",
		stderr = "inherit",
	},
})

if not result.ok then
	error(
		`Rojo sourcemap watcher exited with code {result.code}\n`
			.. `stdout:\n{result.stdout}\n`
			.. `stderr:\n{result.stderr}`
	)
end
