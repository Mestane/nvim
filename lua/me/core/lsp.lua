local home = vim.env.HOME
local keymap = vim.keymap
local opts = { noremap = true, silent = true }

local on_attach = function(client, bufnr)
	opts.buffer = bufnr

	opts.desc = "Go to declaration"
	vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)

	opts.desc = "Show LSP definitions"
	vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)

	opts.desc = "Show LSP implementations"
	vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)

	opts.desc = "See available code actions"
	keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, opts)

	opts.desc = "Smart rename"

	keymap.set("n", "<leader>rn", vim.lsp.buf.rename, opts)

	opts.desc = "Show line diagnostics"
	keymap.set("n", "<leader>e", function()
		vim.diagnostic.open_float({
			border = "rounded",
			source = true,
			scope = "cursor",
		})
	end, opts)

	keymap.set("n", "[d", function()
		vim.diagnostic.jump({
			count = -1,
			float = { border = "rounded", source = true },
		})
	end, { desc = "Go to previous diagnostic" })

	keymap.set("n", "]d", function()
		vim.diagnostic.jump({
			count = 1,
			float = { border = "rounded", source = true },
		})
	end, { desc = "Go to next diagnostic" })

	-- opts.desc = "Show documentation for what is under cursor"
	-- keymap.set("n", "K", vim.lsp.buf.hover, opts)
end

-- Capabilities
local capabilities = vim.lsp.protocol.make_client_capabilities()
local ok_blink, blink = pcall(require, "blink.cmp")
if ok_blink then
	capabilities = blink.get_lsp_capabilities(capabilities)
end

-- Diagnostic signs
local signs = {
	[vim.diagnostic.severity.ERROR] = "",
	[vim.diagnostic.severity.WARN] = "",
	[vim.diagnostic.severity.HINT] = "",
	[vim.diagnostic.severity.INFO] = "",
}

local icons = {
	[vim.diagnostic.severity.ERROR] = " ",
	[vim.diagnostic.severity.WARN] = " ",
	[vim.diagnostic.severity.INFO] = " ",
	[vim.diagnostic.severity.HINT] = " ",
}

local colors = {
	[vim.diagnostic.severity.ERROR] = "DiagnosticError",
	[vim.diagnostic.severity.WARN] = "DiagnosticWarn",
	[vim.diagnostic.severity.INFO] = "DiagnosticInfo",
	[vim.diagnostic.severity.HINT] = "DiagnosticHint",
}

vim.diagnostic.config({
	signs = {
		text = signs,
		numhl = {
			[vim.diagnostic.severity.ERROR] = "DiagnosticSignError",
			[vim.diagnostic.severity.WARN] = "DiagnosticSignWarn",
			[vim.diagnostic.severity.HINT] = "DiagnosticSignHint",
			[vim.diagnostic.severity.INFO] = "DiagnosticSignInfo",
		},
	},
	update_in_insert = false,
	severity_sort = true,
	virtual_text = false,
	float = {
		border = "rounded",
		source = true,
		header = "",
		prefix = function(diag)
			return icons[diag.severity], colors[diag.severity]
		end,
		format = function(diag)
			return string.format("%s %s", diag.code and "[" .. diag.code .. "]" or "", diag.message)
		end,
	},
})

vim.opt.updatetime = 300

-- LSP configs
vim.lsp.config("jsonls", {
	capabilities = capabilities,
	on_attach = on_attach,
	-- settings = {
	-- 	json = {
	-- 		schemas = require("schemastore").json.schemas(),
	-- 		validate = { enable = true },
	-- 	},
	-- },
})
vim.lsp.config("dockerls", { capabilities = capabilities, on_attach = on_attach })
vim.lsp.config("docker_compose_language_service", { capabilities = capabilities, on_attach = on_attach })

vim.lsp.config("hyprls", {
	capabilities = capabilities,
	on_attach = on_attach,
	cmd = { "hyprls" },
	filetypes = { "hyprlang" },
	root_dir = vim.fn.expand("~/.config/hypr"),
	-- root_dir = vim.fn.getcwd(),
	settings = {
		hyprls = {
			preferIgnoreFile = true,
			ignore = { "hyprlock.conf", "hypridle.conf" },
		},
	},
})
--

vim.lsp.config("rust_analyzer", {
	cmd = { "rust-analyzer" },
	root_markers = { "Cargo.toml", ".git" },

	capabilities = capabilities,
	on_attach = on_attach,
	root_dir = function(bufnr, on_dir)
		local file = vim.api.nvim_buf_get_name(bufnr)
		local found = vim.fs.find(function(name, dir)
			if name ~= "Cargo.toml" then
				return false
			end
			for _, l in ipairs(vim.fn.readfile(dir .. "/" .. name)) do
				if l:match("^%[workspace%]") then
					return true
				end
			end
			return false
		end, { path = vim.fs.dirname(file), upward = true, limit = 1 })[1]
		on_dir(found and vim.fs.dirname(found) or vim.fs.root(bufnr, "Cargo.toml"))
	end,

	settings = {
		["rust-analyzer"] = {
			rustfmt = { overrideCommand = { "rustfmt" } },
			diagnostics = { enable = true, experimental = { enable = true } },
			check = { command = "clippy", enable = true },
			cargo = { allFeatures = true },
			procMacro = { enable = true },
			-- linkedProjects = {
			-- 	"./Cargo.toml",
			-- 	"./crates/gpui/Cargo.toml",
			-- 	"./crates/gpui-linux/Cargo.toml",
			-- },
		},
	},
})

vim.lsp.config("cssls", { capabilities = capabilities, on_attach = on_attach })

vim.lsp.config("bashls", {
	capabilities = capabilities,
	on_attach = on_attach,
	cmd = { "bash-language-server", "start" },
	filetypes = { "sh", "bash", "zsh" },
	root_markers = { ".git", ".bashrc", ".bash_profile" },
})

vim.lsp.config("gopls", { capabilities = capabilities, on_attach = on_attach })

vim.lsp.config("pyright", {
	root_markers = { ".git", "setup.py", "setup.cfg", "pyproject.toml" },
	settings = {
		python = {
			venvPath = home .. "/.pyenv/versions",
			venv = "fabric-widget",
			analysis = {
				autoSearchPaths = true,
				diagnosticMode = "workspace",
				useLibraryCodeForTypes = true,
				autoImportCompletions = true,
				indexing = true,
				typeCheckingMode = "basic",
				reportUndefinedVariable = "warning",
				reportMissingImports = "error",
				reportUnusedImport = "error",
			},
		},
	},
	on_attach = on_attach,
	capabilities = capabilities,
})

vim.lsp.config("emmet_ls", {
	on_attach = on_attach,
	capabilities = capabilities,
	filetypes = {
		-- "html",
		-- "typescriptreact",
		-- "javascriptreact",
		"css",
		"sass",
		"scss",
		"less",
		"svelte",
	},
})

vim.lsp.config("lemminx", { capabilities = capabilities, on_attach = on_attach })
vim.lsp.config("jqls", { capabilities = capabilities, on_attach = on_attach })
vim.lsp.config("marksman", { capabilities = capabilities, on_attach = on_attach, filetypes = { "markdown" } })

vim.lsp.config("qmlls", {
	capabilities = capabilities,
	on_attach = on_attach,
	cmd = { "qmlls" },
	filetypes = { "qml", "qmljs" },
	root_markers = { "shell.qml", ".git" },
})

vim.lsp.config("yamlls", {
	capabilities = capabilities,
	on_attach = on_attach,
	settings = {
		yaml = {
			schemaStore = {
				enable = false,
				url = "",
				-- url = "https://www.schemastore.org/api/json/catalog.json",
			},
			schemas = require("schemastore").yaml.schemas(),
			validate = true,
			completion = true,
			hover = true,
		},
	},
})

vim.lsp.config("clangd", {
	on_attach = on_attach,
	capabilities = capabilities,
})

vim.lsp.config("ts_ls", {
	on_attach = on_attach,
	capabilities = capabilities,
	init_options = {
		preferences = {
			importModuleSpecifierPreference = "non-relative",
			includeInlayParameterNameHints = "literals",
		},
	},
})

vim.lsp.config("lua_ls", {
	capabilities = capabilities,
	on_attach = on_attach,
	settings = {
		Lua = {
			diagnostics = { globals = { "vim", "Snacks" } },
			workspace = {
				library = {
					[vim.fn.expand("$VIMRUNTIME/lua")] = true,
					[vim.fn.stdpath("config") .. "/lua"] = true,
				},
			},
		},
	},
})

vim.lsp.config("kotlin_lsp", {
	-- cmd = {
	-- 	vim.fn.expand("~/.local/opt/kotlin-lsp/current/bin/intellij-server"),
	-- 	"--stdio",
	-- },
	cmd = {
		vim.fn.stdpath("data") .. "/mason/bin/intellij-server",
		"--stdio",
	},

	cmd_env = {
		JAVA_HOME = "/usr/lib/jvm/java-21-openjdk",
	},

	capabilities = capabilities,
	on_attach = on_attach,

	filetypes = {
		"kotlin",
	},

	root_markers = {
		{ "settings.gradle.kts", "settings.gradle" },
		{ "build.gradle.kts", "build.gradle", "pom.xml", "workspace.json" },
	},

	-- single_file_support eski nvim-lspconfig anahtarıydı; vim.lsp.config'te
	-- karşılığı workspace_required.
	workspace_required = true,
})

-- vim.lsp.config("gradle_ls", {
-- 	cmd = {
-- 		vim.fn.stdpath("data") .. "/mason/bin/gradle-language-server",
-- 	},
--
-- 	capabilities = capabilities,
-- 	on_attach = on_attach,
--
-- 	filetypes = {
-- 		"groovy",
-- 		"kotlin",
-- 	},
--
-- 	root_markers = {
-- 		"settings.gradle",
-- 		"build.gradle",
-- 	},
--
-- 	init_options = {
-- 		settings = {
-- 			gradleWrapperEnabled = true,
-- 		},
-- 	},
-- })

-- Enable LSP servers
vim.lsp.enable("docker_compose_language_service")
vim.lsp.enable("dockerls")
vim.lsp.enable("rust_analyzer")
vim.lsp.enable("cssls")
vim.lsp.enable("bashls")
vim.lsp.enable("hyprls")
vim.lsp.enable("clangd")
vim.lsp.enable("gopls")
vim.lsp.enable("qmlls")
vim.lsp.enable("jsonls")
vim.lsp.enable("pyright")
vim.lsp.enable("emmet_ls")
vim.lsp.enable("lemminx")
vim.lsp.enable("jqls")
vim.lsp.enable("marksman")
vim.lsp.enable("kotlin_lsp")
vim.lsp.enable("yamlls")
vim.lsp.enable("lua_ls")
vim.lsp.enable("ts_ls")

vim.api.nvim_set_hl(0, "@lsp.mod.static", { italic = true })
