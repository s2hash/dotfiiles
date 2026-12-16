-- Uses GDB's native DAP interpreter (requires gdb >= 14).
-- Rust uses rust-gdb (ships with rustup / the rust package) so Rust types
-- (Vec, String, Option, ...) are pretty printed.
local dap = require("dap")

dap.adapters.gdb = {
	type = "executable",
	command = "gdb",
	args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
}

dap.adapters["rust-gdb"] = {
	type = "executable",
	command = "rust-gdb",
	args = { "--interpreter=dap", "--eval-command", "set print pretty on" },
}

local function pick_program()
	return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
end

local function pick_args()
	return require("dap.utils").splitstr(vim.fn.input("Arguments: "))
end

-- Build with cargo and return the path of the produced binary.
-- Parses cargo's JSON output so it works when the binary name differs from the
-- directory name, and inside workspaces. Prompts if there are multiple binaries.
local function cargo_build()
	local lines = vim.fn.systemlist({ "cargo", "build", "--message-format=json" })
	if vim.v.shell_error ~= 0 then
		error("cargo build failed")
	end
	local bins = {}
	for _, line in ipairs(lines) do
		local ok, msg = pcall(vim.json.decode, line)
		if ok and type(msg) == "table" and msg.reason == "compiler-artifact" and msg.executable ~= vim.NIL and msg.executable then
			if vim.tbl_contains(msg.target.kind, "bin") then
				table.insert(bins, msg.executable)
			end
		end
	end
	if #bins == 0 then
		error("cargo build produced no binary")
	elseif #bins == 1 then
		return bins[1]
	end
	return require("dap.ui").pick_one(bins, "Select binary: ", function(p)
		return vim.fn.fnamemodify(p, ":t")
	end)
end

local function make_configs(adapter)
	return {
		{
			name = "Launch file",
			type = adapter,
			request = "launch",
			program = pick_program,
			cwd = "${workspaceFolder}",
			stopAtBeginningOfMainSubprogram = false,
		},
		{
			name = "Launch file with arguments",
			type = adapter,
			request = "launch",
			program = pick_program,
			args = pick_args,
			cwd = "${workspaceFolder}",
			stopAtBeginningOfMainSubprogram = false,
		},
		{
			name = "Select and attach to process",
			type = adapter,
			request = "attach",
			program = pick_program,
			pid = function()
				local name = vim.fn.input("Executable name (filter): ")
				return require("dap.utils").pick_process({ filter = name })
			end,
			cwd = "${workspaceFolder}",
		},
		{
			name = "Attach to gdbserver :1234",
			type = adapter,
			request = "attach",
			target = "localhost:1234",
			program = pick_program,
			cwd = "${workspaceFolder}",
		},
	}
end

dap.configurations.c = make_configs("gdb")
dap.configurations.cpp = dap.configurations.c

dap.configurations.rust = make_configs("rust-gdb")
table.insert(dap.configurations.rust, 3, {
	name = "Cargo build & debug",
	type = "rust-gdb",
	request = "launch",
	program = cargo_build,
	args = pick_args,
	cwd = "${workspaceFolder}",
	stopAtBeginningOfMainSubprogram = false,
})
