return {
	{
		"zbirenbaum/copilot.lua",

		cmd = "Copilot",
		event = "InsertEnter",
		-- Blink.cmp integration
		-- init = function()
		-- 	local group = vim.api.nvim_create_augroup("CopilotBlinkCmp", { clear = true })
		--
		-- 	vim.api.nvim_create_autocmd("User", {
		-- 		group = group,
		-- 		pattern = "BlinkCmpMenuOpen",
		-- 		callback = function()
		-- 			require("copilot.suggestion").dismiss()
		-- 			vim.b.copilot_suggestion_hidden = true
		-- 		end,
		-- 	})
		--
		-- 	vim.api.nvim_create_autocmd("User", {
		-- 		group = group,
		-- 		pattern = "BlinkCmpMenuClose",
		-- 		callback = function()
		-- 			vim.b.copilot_suggestion_hidden = false
		-- 		end,
		-- 	})
		-- end,

		opts = {
			-- Files and directories to ignore
			should_attach = function(buf_id, bufname)
				-- Ignore special and unlisted buffers
				if not vim.bo[buf_id].buflisted or vim.bo[buf_id].buftype ~= "" then
					return false
				end

				local filename = vim.fn.fnamemodify(bufname, ":t"):lower()

				local filepath = "/" .. vim.fs.normalize(bufname):gsub("^/+", "") .. "/"

				-- Files to ignore
				local ignored_files = {
					"^%.env", -- .env, .env.local
					"^secrets?%..+", -- secret.json, secrets.yaml
					"%.pem$", -- Certificates
					"%.key$", -- Private keys
					"%.p12$",
					"%.pfx$",
				}

				for _, pattern in ipairs(ignored_files) do
					if filename:match(pattern) then
						return false
					end
				end

				-- Directories to ignore
				local ignored_dirs = {
					"/node_modules/",
					"/vendor/",
					"/build/",
					"/dist/",
					"/target/",
				}

				for _, dir in ipairs(ignored_dirs) do
					if filepath:find(dir, 1, true) then
						return false
					end
				end

				return true
			end,

			-- Inline suggestions
			suggestion = {
				enabled = true,
				auto_trigger = false,
				hide_during_completion = true,

				keymap = {
					accept = "<C-o>",
					accept_word = "<C-[>",
					accept_line = false,
					next = "<M-]>",
					prev = "<M-[>",
					dismiss = "<C-]>",
					-------------------------------------------------
					-- accept = "<M-l>",
					-- accept_word = false,
					-- accept_line = false,
					-- next = "<M-]>",
					-- prev = "<M-[>",
					-- dismiss = "<C-]>",
				},
			},

			-- Disable suggestion panel
			panel = {
				enabled = false,
			},
		},
	},
}
