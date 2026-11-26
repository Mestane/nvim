---@type integer?
local prev_tab = nil

-- mevcut tab bir diffview tabı mı?
local function in_diffview_tab()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local buf = vim.api.nvim_win_get_buf(win)
		if vim.bo[buf].filetype == "DiffviewFiles" or vim.bo[buf].filetype == "DiffviewFileHistory" then
			return true
		end
		if vim.api.nvim_buf_get_name(buf):match("^diffview://") then
			return true
		end
	end
	return false
end

local function remember_tab()
	if in_diffview_tab() then
		return -- zaten diffview içindeyiz, kaydı bozma
	end
	prev_tab = vim.api.nvim_get_current_tabpage()
end

local function restore_tab()
	local target = prev_tab
	prev_tab = nil
	if not target then
		return
	end
	-- diffview tab'ı kapatma işini bitirsin, sonra geri dön
	vim.schedule(function()
		if vim.api.nvim_tabpage_is_valid(target) and vim.api.nvim_get_current_tabpage() ~= target then
			vim.api.nvim_set_current_tabpage(target)
		end
	end)
end

---@param cmd string
local function open(cmd)
	return function()
		remember_tab()
		vim.cmd(cmd)
	end
end

return {
	"sindrets/diffview.nvim",
	dependencies = { "nvim-lua/plenary.nvim" },
	cmd = {
		"DiffviewOpen",
		"DiffviewClose",
		"DiffviewFileHistory",
		"DiffviewToggleFiles",
		"DiffviewFocusFiles",
	},
	keys = {
		{ "<leader>vv", open("DiffviewOpen"), desc = "Diffview Open" },
		{ "<leader>vc", "<cmd>DiffviewClose<cr>", desc = "Diffview Close" },
		{ "<leader>vh", open("DiffviewFileHistory"), desc = "Diffview File History" },
		{ "<leader>vf", open("DiffviewFileHistory %"), desc = "Diffview Current File History" },
		{ "<leader>vk", open("DiffviewOpen HEAD -- %"), desc = "Diff file vs HEAD" },
	},
	config = function()
		-- local actions = require("diffview.actions")
		require("diffview").setup({
			diff_binaries = false,
			enhanced_diff_hl = true,
			git_cmd = { "git" },
			hg_cmd = { "hg" },
			use_icons = true,
			show_help_hints = true,
			watch_index = true,
			icons = {
				folder_closed = "",
				folder_open = "",
			},
			signs = {
				fold_closed = "",
				fold_open = "",
				done = "✓",
			},
			view = {
				default = {
					layout = "diff2_horizontal",
					disable_diagnostics = false,
					winbar_info = true,
				},
				merge_tool = {
					layout = "diff3_horizontal",
					disable_diagnostics = true,
					winbar_info = true,
				},
				file_history = {
					layout = "diff2_horizontal",
					disable_diagnostics = false,
					winbar_info = true,
				},
			},
			file_panel = {
				listing_style = "tree",
				tree_options = {
					flatten_dirs = true,
					folder_statuses = "only_folded",
				},
				win_config = {
					position = "left",
					width = 35,
					win_opts = {},
				},
			},
			file_history_panel = {
				log_options = {
					git = {
						single_file = { diff_merges = "combined" },
						multi_file = { diff_merges = "first-parent" },
					},
					hg = {
						single_file = {},
						multi_file = {},
					},
				},
				win_config = {
					position = "bottom",
					height = 16,
					win_opts = {},
				},
			},
			commit_log_panel = { win_config = {} },
			default_args = {
				DiffviewOpen = {},
				DiffviewFileHistory = {},
			},
			hooks = {
				view_opened = function()
					for _, client in ipairs(vim.lsp.get_clients({ name = "hyprls" })) do
						client:stop()
					end
				end,
				view_closed = function()
					restore_tab()

					vim.defer_fn(function()
						for _, client in ipairs(vim.lsp.get_clients({ name = "hyprls" })) do
							if not client:is_stopped() then
								return -- hâlâ canlı bir client var
							end
						end

						local buf = vim.api.nvim_get_current_buf()
						if vim.bo[buf].filetype == "hyprlang" then
							vim.lsp.start({
								name = "hyprls",
								cmd = { "hyprls" },
								root_dir = vim.fs.normalize("~/.config/hypr"),
							})
						end
					end, 100)
				end,
			},
			keymaps = {},
		})
	end,
}
