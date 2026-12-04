local process = (require :: any)("@lune/process")

local function run(command: string, args: { string })
	print(`> {command} {table.concat(args, " ")}`)

	local result = process.exec(command, args, {
		stdio = {
			stdout = "inherit",
			stderr = "inherit",
		},
	})

	if not result.ok then
		error(
			`Command failed with exit code {result.code}\n`
				.. `stdout:\n{result.stdout}\n`
				.. `stderr:\n{result.stderr}`
		)
	end
end

print(`=== [Better Ragdoll] Bootstrapping ===`)

print("\n--- Installing Wally packages ---")

run("wally", {
	"install",
})

print("\n--- Generating Rojo sourcemap ---")

run("rojo", {
	"sourcemap",
	"dev.project.json",
	"--include-non-scripts",
	"--output",
	"sourcemap.json",
})

print("\n--- Generating Wally package types ---")

run("wally-package-types", {
	"--sourcemap",
	"sourcemap.json",
	"Packages",
})

print(`\n=== [GGO] Bootstrap Successful ===`)
