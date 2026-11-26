-- return {
-- 	{
-- 		"JavaHello/spring-boot.nvim",
-- 		-- ft = { "java", "yaml", "jproperties" },
-- 		ft = { "yaml", "jproperties" },
-- 		dependencies = {
-- 			-- "mfussenegger/nvim-jdtls",
-- 			"ibhagwan/fzf-lua",
-- 		},
-- 		opts = {},
-- 	},
-- }

-- bu
return {
    -- enabled = false,
	"JavaHello/spring-boot.nvim",
	lazy = false,
	-- ft = { "java", "yaml", "jproperties" },
	dependencies = {
		"mfussenegger/nvim-jdtls", -- or nvim-java, nvim-lspconfig
		"ibhagwan/fzf-lua", -- 可选，用于符号选择等UI功能。也可以使用其他选择器（例如 telescope.nvim）。
	},
	opts = {},
}

-- {
-- 	"elmcgill/springboot-nvim",
-- 	dependencies = {
-- 		"neovim/nvim-lspconfig",
-- 		"mfussenegger/nvim-jdtls",
-- 	},
-- 	config = function()
-- 		local springboot_nvim = require("springboot-nvim")
-- 		vim.keymap.set("n", "<leader>Jr", springboot_nvim.boot_run, { desc = "Spring Boot Run Project" })
-- 		vim.keymap.set("n", "<leader>Jc", springboot_nvim.generate_class, { desc = "Java Create Class" })
-- 		vim.keymap.set("n", "<leader>Ji", springboot_nvim.generate_interface, { desc = "Java Create Interface" })
-- 		vim.keymap.set("n", "<leader>Je", springboot_nvim.generate_enum, { desc = "Java Create Enum" })
-- 		springboot_nvim.setup({})
-- 	end,
-- },
