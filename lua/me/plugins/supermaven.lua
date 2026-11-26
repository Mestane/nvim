return {
	"supermaven-inc/supermaven-nvim",
	event = "VeryLazy",
	enabled = false,
	opts = {

		keymaps = {
			accept_suggestion = "<C-o>",
			clear_suggestion = "<C-]>",
			accept_word = "<C-[>",
		},
		ignore_filetypes = {
			["leetcode.nvim"] = true,
			["grug-far"] = true,
			-- ["java"] = true,
			["qml"] = true,
			["xml"] = true,
			["groovy"] = true,
			["toml"] = true,
			["kotlin"] = true,
			["yaml"] = true,
			["json"] = true,
		},
		-- color = {},
		-- log_level = "info",
		disable_inline_completion = false,
		disable_keymaps = false,
	},
}
--
