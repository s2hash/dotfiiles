-- Download lldb from https://github.com/vadimcn/codelldb/releases/tag/v1.12.2
-- unzip the file like unzip codelldb-darwin-arm64.vsix -d codelldb
-- move the codelldb folder to ~/.local/share/
-- use the file from ~/.local/share/codelldb/extension/adapter/codelldb
local dap = require("dap")
dap.adapters.codelldb = {
	type = "executable",
	command = vim.fn.expand("~/.local/share/codelldb/extension/adapter/codelldb"),

	-- On windows you may have to uncomment this:
	-- detached = false,
}
dap.configurations.c = {
	{
		name = "Launch file",
		type = "codelldb",
		request = "launch",
		program = function()
			return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
		end,
		cwd = "${workspaceFolder}",
		stopOnEntry = false,
	},
	{
		name = "Launch file with arguments",
		type = "codelldb",
		request = "launch",
		program = function()
			return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
		end,
		args = function()
			return require("dap.utils").splitstr(vim.fn.input("Arguments: "))
		end,
		cwd = "${workspaceFolder}",
		stopOnEntry = false,
	},
	{
		name = "Cargo build & debug",
		type = "codelldb",
		request = "launch",
		program = function()
			vim.fn.system("cargo build")
			if vim.v.shell_error ~= 0 then
					error("cargo build failed")
			end
			local name = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
			return vim.fn.getcwd() .. "/target/debug/" .. name
		end,
		args = function()
			return require("dap.utils").splitstr(vim.fn.input("Arguments: "))
		end,
		cwd = "${workspaceFolder}",
		stopOnEntry = false,
	},
}

dap.configurations.cpp = dap.configurations.c
dap.configurations.rust = dap.configurations.c
