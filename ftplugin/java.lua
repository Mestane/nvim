local jdtls = require("jdtls")

local data_dir = vim.fn.stdpath("data")
local mason_dir = data_dir .. "/mason"

local jdtls_bin = mason_dir .. "/bin/jdtls"
local lombok_jar = mason_dir .. "/share/jdtls/lombok.jar"

-- ============================================================================
-- Project root
-- ============================================================================

local root_markers = {
	".git",
	"mvnw",
	"gradlew",
	"pom.xml",
	"build.gradle",
	"build.gradle.kts",
	"settings.gradle",
	"settings.gradle.kts",
}

local root_dir = require("jdtls.setup").find_root(root_markers)

if not root_dir or root_dir == "" then
	return
end

-- ============================================================================
-- JDTLS workspace
-- ============================================================================

local project_name = vim.fn.fnamemodify(root_dir, ":p:h:t")

local project_hash = vim.fn.sha256(root_dir):sub(1, 8)

local workspace_dir = string.format("%s/site/java/workspace-root/%s-%s", data_dir, project_name, project_hash)

-- ============================================================================
-- JDTLS bundles
-- ============================================================================

local bundles = {}

-- --------------------------------------------------------------------------
-- Java Debug Adapter
-- --------------------------------------------------------------------------

local java_debug_bundles =
	vim.fn.glob(mason_dir .. "/share/java-debug-adapter/com.microsoft.java.debug.plugin-*.jar", false, true)

vim.list_extend(bundles, java_debug_bundles)

-- --------------------------------------------------------------------------
-- Java Test
-- --------------------------------------------------------------------------

local java_test_bundles = vim.fn.glob(mason_dir .. "/share/java-test/*.jar", false, true)

local excluded_test_bundles = {
	["com.microsoft.java.test.runner-jar-with-dependencies.jar"] = true,
	["jacocoagent.jar"] = true,
}

for _, jar in ipairs(java_test_bundles) do
	local filename = vim.fn.fnamemodify(jar, ":t")

	if not excluded_test_bundles[filename] then
		table.insert(bundles, jar)
	end
end

-- --------------------------------------------------------------------------
-- Spring Boot Tools
-- --------------------------------------------------------------------------

local ok_spring_boot, spring_boot = pcall(require, "spring_boot")

if ok_spring_boot then
	local spring_extensions = spring_boot.java_extensions()

	if spring_extensions then
		vim.list_extend(bundles, spring_extensions)
	end
end

-- ============================================================================
-- LSP capabilities
-- ============================================================================

local capabilities = vim.lsp.protocol.make_client_capabilities()

local ok_blink, blink = pcall(require, "blink.cmp")

if ok_blink then
	capabilities = blink.get_lsp_capabilities(capabilities)
end


local on_attach = function(client, bufnr)
	local opts = {
		noremap = true,
		silent = true,
		buffer = bufnr,
	}

	-- ------------------------------------------------------------------------
	-- Declaration
	-- ------------------------------------------------------------------------

	vim.keymap.set(
		"n",
		"gD",
		vim.lsp.buf.declaration,
		vim.tbl_extend("force", opts, {
			desc = "Go to declaration",
		})
	)

	-- ------------------------------------------------------------------------
	-- Smart definition
	-- ------------------------------------------------------------------------

	vim.keymap.set(
		"n",
		"gd",
		function()
			local word = vim.fn.expand("<cword>")

			local source_buf = vim.api.nvim_get_current_buf()
			local node = vim.treesitter.get_node()

			local arg_count = -1

			while node do
				if node:type() == "method_invocation" then
					for child in node:iter_children() do
						if child:type() == "argument_list" then
							local args = vim.treesitter.get_node_text(child, source_buf)

							args = args:gsub("^%(", ""):gsub("%)$", ""):gsub("%s+", "")

							if args == "" then
								arg_count = 0
							else
								local _, count = args:gsub(",", "")
								arg_count = count + 1
							end
						end
					end

					break
				end

				node = node:parent()
			end

			vim.lsp.buf.definition({
				on_list = function(options)
					if not options or not options.items or #options.items == 0 then
						return
					end

					---@diagnostic disable-next-line: param-type-mismatch
					vim.fn.setqflist({}, " ", options)

					vim.cmd("cfirst")

					vim.schedule(function()
						local pos = vim.api.nvim_win_get_cursor(0)

						if pos[1] > 1 then
							return
						end

						local parser = vim.treesitter.get_parser(0, "java")

						if not parser then
							vim.fn.search("\\<" .. word .. "\\>", "w")
							return
						end

						local tree = parser:parse()[1]
						local root = tree:root()

						local query = vim.treesitter.query.parse(
							"java",
							[[
							(method_declaration
								name: (identifier) @method_name
								parameters: (formal_parameters) @params)
						]]
						)

						for id, node2, _ in query:iter_captures(root, 0) do
							local capture_name = query.captures[id]

							if capture_name == "method_name" then
								local name = vim.treesitter.get_node_text(node2, 0)

								if name == word then
									local param_node = node2:next_named_sibling()

									if param_node and arg_count >= 0 then
										local params_text = vim.treesitter.get_node_text(param_node, 0)

										params_text = params_text:gsub("^%(", ""):gsub("%)$", ""):gsub("%s+", "")

										local param_count = 0

										if params_text ~= "" then
											local _, count = params_text:gsub(",", "")

											param_count = count + 1
										end

										if param_count == arg_count then
											local row, col = node2:start()

											vim.api.nvim_win_set_cursor(0, { row + 1, col })

											return
										end
									else
										local row, col = node2:start()

										vim.api.nvim_win_set_cursor(0, { row + 1, col })

										return
									end
								end
							end
						end

						vim.fn.search("\\<" .. word .. "\\>", "w")
					end)
				end,
			})
		end,
		vim.tbl_extend("force", opts, {
			desc = "Go to definition",
		})
	)

	-- ------------------------------------------------------------------------
	-- Normal LSP mappings
	-- ------------------------------------------------------------------------

	vim.keymap.set(
		"n",
		"gv",
		vim.lsp.buf.definition,
		vim.tbl_extend("force", opts, {
			desc = "Show LSP definitions",
		})
	)

	vim.keymap.set(
		"n",
		"gi",
		vim.lsp.buf.implementation,
		vim.tbl_extend("force", opts, {
			desc = "Show LSP implementations",
		})
	)

	vim.keymap.set(
		"n",
		"gt",
		vim.lsp.buf.type_definition,
		vim.tbl_extend("force", opts, {
			desc = "Show LSP type definitions",
		})
	)

	vim.keymap.set(
		{ "n", "v" },
		"<leader>ca",
		vim.lsp.buf.code_action,
		vim.tbl_extend("force", opts, {
			desc = "See available code actions",
		})
	)

	vim.keymap.set(
		"n",
		"<leader>rn",
		vim.lsp.buf.rename,
		vim.tbl_extend("force", opts, {
			desc = "Smart rename",
		})
	)

	vim.keymap.set(
		"n",
		"<leader>e",
		vim.diagnostic.open_float,
		vim.tbl_extend("force", opts, {
			desc = "Show line diagnostics",
		})
	)

	vim.keymap.set(
		"n",
		"[d",
		function()
			vim.diagnostic.jump({
				count = -1,
				float = true,
			})
		end,
		vim.tbl_extend("force", opts, {
			desc = "Previous diagnostic",
		})
	)

	vim.keymap.set(
		"n",
		"]d",
		function()
			vim.diagnostic.jump({
				count = 1,
				float = true,
			})
		end,
		vim.tbl_extend("force", opts, {
			desc = "Next diagnostic",
		})
	)

	-- vim.keymap.set(
	-- 	"n",
	-- 	"K",
	-- 	vim.lsp.buf.hover,
	-- 	vim.tbl_extend("force", opts, {
	-- 		desc = "Show documentation",
	-- 	})
	-- )

	-- ------------------------------------------------------------------------
	-- JDTLS refactoring
	-- ------------------------------------------------------------------------

	vim.keymap.set("v", "<leader>rv", function()
		jdtls.extract_variable(true)
	end, {
		buffer = bufnr,
		silent = true,
		desc = "Java Extract Variable",
	})

	vim.keymap.set("v", "<leader>rc", function()
		jdtls.extract_constant(true)
	end, {
		buffer = bufnr,
		silent = true,
		desc = "Java Extract Constant",
	})

	vim.keymap.set("v", "<leader>rm", function()
		jdtls.extract_method(true)
	end, {
		buffer = bufnr,
		silent = true,
		desc = "Java Extract Method",
	})
end

-- ============================================================================
-- JDTLS config
-- ============================================================================

local config = {
	-- ------------------------------------------------------------------------
	-- Server command
	-- ------------------------------------------------------------------------

	cmd = {
		jdtls_bin,

		-- JDTLS'nin JVM'ine gönderilir.
		"--jvm-arg=-javaagent:" .. lombok_jar,

		-- JDTLS heap üst sınırı. 2G, VS Code Java eklentisinin varsayılanı;
		-- tek projelik çalışmada yeterli.
		"--jvm-arg=-Xmx2g",

		"-data",
		workspace_dir,
	},

	-- JDTLS server JVM'i.
	--
	-- JDTLS 1.63+ bundle'ları en az Java 25 istiyor (osgi.ee JavaSE-25);
	-- daha düşük bir JDK ile başlatınca exit code 13 ile düşer. Burada açıkça
	-- verilmezse ortamdaki JAVA_HOME (/usr/lib/jvm/default) kullanılır ve sistem
	-- varsayılanı 25'in altına inerse JDTLS açılmaz.
	--
	-- Buradaki Java, projenin compile/runtime Java sürümünden ve Gradle'ın
	-- kullandığı Java'dan bağımsızdır (onlar aşağıda ayarlanıyor).
	-- cmd_env = {
	-- 	JAVA_HOME = "/usr/lib/jvm/java-27-openjdk",
	-- },

	root_dir = root_dir,

	capabilities = capabilities,

	on_attach = on_attach,

	-- Text changes Neovim tarafında zaten varsayılan olarak debounce edilir.
	flags = {
		debounce_text_changes = 150,
	},

	settings = {
		java = {
			-- ==================================================================
			-- Gradle import
			-- ==================================================================

			import = {
				gradle = {
					java = {
						-- JDTLS'in Gradle'ı başlattığı Java. Ayarlanmazsa JDTLS
						-- kendi JVM'ini (27) verir ve terminaldeki daemon'la
						-- paylaşılamayan ayrı daemon'lar açılır.
						-- ~/.gradle/gradle.properties'teki org.gradle.java.home
						-- ile aynı olmalı.
						home = "/usr/lib/jvm/java-21-openjdk",
					},
				},
			},

			-- ==================================================================
			-- Java runtimes
			-- ==================================================================

			configuration = {
				updateBuildConfiguration = "automatic",

				runtimes = {
					{
						name = "JavaSE-11",
						path = "/usr/lib/jvm/java-11-openjdk",
					},

					{
						name = "JavaSE-17",
						path = "/usr/lib/jvm/java-17-openjdk",
					},

					{
						name = "JavaSE-21",
						path = "/usr/lib/jvm/java-21-openjdk",
						default = true,
					},

					{
						name = "JavaSE-27",
						path = "/usr/lib/jvm/java-27-openjdk",
					},
				},
			},

			-- ==================================================================
			-- Completion
			-- ==================================================================

			completion = {
				favoriteStaticMembers = {
					"org.hamcrest.MatcherAssert.assertThat",
					"org.hamcrest.Matchers.*",
					"org.hamcrest.CoreMatchers.*",
					"org.junit.jupiter.api.Assertions.*",
					"java.util.Objects.requireNonNull",
				},

				importOrder = {
					"java",
					"javax",
					"com",
					"org",
				},

				guessMethodArguments = true,

				filteredTypes = {
					"com.sun.*",
					"sun.*",
					"jdk.*",
					"java.awt.*",
				},
			},

			-- ==================================================================
			-- Sources / imports
			-- ==================================================================

			sources = {
				organizeImports = {
					starThreshold = 9999,
					staticStarThreshold = 9999,
				},
			},

			-- ==================================================================
			-- Decompiled sources
			-- ==================================================================

			contentProvider = {
				preferred = "cfr",
			},

			-- ==================================================================
			-- JDT LS extensions
			-- ==================================================================

			jdt = {
				ls = {
					kotlinSupport = {
						enabled = true,
					},
				},
			},

			-- ==================================================================
			-- Maven / Eclipse
			-- ==================================================================

			maven = {
				downloadSources = true,
			},

			eclipse = {
				downloadSources = true,
			},

			-- ==================================================================
			-- References / code lens
			-- ==================================================================

			references = {
				includeDecompiledSources = true,
			},

			referencesCodeLens = {
				enabled = false,
			},

			-- Sunucu string bekler: "none" | "types" | "methods" | "all"
			implementationCodeLens = "none",

			-- ==================================================================
			-- Signature help
			-- ==================================================================

			signatureHelp = {
				enabled = true,
			},

			-- ==================================================================
			-- Inlay hints
			-- ==================================================================

			inlayHints = {
				parameterNames = {
					enabled = "all",
				},
			},
		},
	},

	-- ------------------------------------------------------------------------
	-- JDTLS extensions
	-- ------------------------------------------------------------------------

	init_options = {
		bundles = bundles,
	},
}

jdtls.start_or_attach(config)
