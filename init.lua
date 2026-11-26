-- local lsp_log = vim.lsp.log
--
-- if not vim.g.kulala_lsp_log_filter_installed then
-- 	vim.g.kulala_lsp_log_filter_installed = true
--
-- 	for _, level in ipairs({
-- 		"error",
-- 		"warn",
-- 		"info",
-- 		"debug",
-- 		"trace",
-- 	}) do
-- 		local original = lsp_log[level]
--
-- 		lsp_log[level] = function(...)
-- 			local args = { ... }
--
-- 			for _, arg in ipairs(args) do
-- 				if type(arg) == "string" and arg:find("LSP%[kulala%-core%-lsp%]") then
-- 					return false
-- 				end
-- 			end
--
-- 			return original(...)
-- 		end
-- 	end
-- end

require("me.core.options")
require("me.core.keymaps")
require("me.config.lazy")
require("me.core.lsp")
