-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"--branch=stable",
		lazyrepo,
		lazypath,
	})
	-- local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	-- if vim.v.shell_error ~= 0 then
	-- 	vim.api.nvim_echo({
	-- 		{ "Failed to clone lazy.nvim:\n", "ErrorMsg" },
	-- 		{ out, "WarningMsg" },
	-- 		{ "\nPress any key to exit..." },
	-- 	}, true, {})
	-- 	vim.fn.getchar()
	-- 	os.exit(1)
	-- end
end
vim.opt.rtp:prepend(lazypath)

-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)
-- vim.g.mapleader = " "
-- vim.g.maplocalleader = "\\"

-- Setup lazy.nvim
require("lazy").setup({
	rocks = { enabled = false },
	spec = {
		-- import your plugins
		{ import = "me.plugins" },
	},
	git = {
		timeout = 900, -- default is 120 , but for some plugins (e.g. avente.nvim) it might be necessary to increase this value
	},
	checker = {
		enabled = false,
		notify = false,
	},
	change_detection = {
		notify = false,
	},
	-- Configure any other settings here. See the documentation for more details.
	-- colorscheme that will be used when installing plugins.
	install = { colorscheme = { "catppuccin-nvim" } },
	-- install = { colorscheme = { "tokyonight-storm" } },
	-- automatically check for plugin updates
})
