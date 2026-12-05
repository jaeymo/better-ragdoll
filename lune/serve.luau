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

run("rojo", {
	"serve",
	"./dev.project.json",
})
