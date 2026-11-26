return {
	"nanozuki/tabby.nvim",
	event = "VimEnter",

	dependencies = {
		"nvim-tree/nvim-web-devicons",
	},

	config = function()
		vim.opt.showtabline = 2

		local tab_name = require("tabby.feature.tab_name")

		-- tabline'da yok sayılacak pencereler: float'lar + yardımcı paneller
		local hidden_filetypes = {
			Avante = true,
			AvanteInput = true,
			AvanteSelectedFiles = true,
			snacks_layout_box = true,
		}

		local function is_hidden_win(winid)
			if not vim.api.nvim_win_is_valid(winid) then
				return true
			end
			if vim.api.nvim_win_get_config(winid).relative ~= "" then
				return true -- floating window
			end
			return hidden_filetypes[vim.bo[vim.api.nvim_win_get_buf(winid)].filetype] == true
		end

		-- tek geçişte: buffer -> kaç farklı tabda görünüyor
		local function buf_tab_count()
			local count = {}
			for _, tabid in ipairs(vim.api.nvim_list_tabpages()) do
				local seen = {}
				for _, w in ipairs(vim.api.nvim_tabpage_list_wins(tabid)) do
					if not is_hidden_win(w) then
						local buf = vim.api.nvim_win_get_buf(w)
						if not seen[buf] then
							seen[buf] = true
							count[buf] = (count[buf] or 0) + 1
						end
					end
				end
			end
			return count
		end

		local function is_duplicated(tabid, counts)
			for _, w in ipairs(vim.api.nvim_tabpage_list_wins(tabid)) do
				if not is_hidden_win(w) and (counts[vim.api.nvim_win_get_buf(w)] or 0) > 1 then
					return true
				end
			end
			return false
		end

		local colors = {
			bg = "#131317",
			bg_sel = "#1e1e2e",
			fg = "#cdd6f4",
			fg1 = "#a1a6b7",
			fg_dim = "#26262d",
			fg_dim2 = "#313244",
			mauve = "#cba6f7",
			red = "#f38ba8",
			yellow = "#f9e2af",
			blue = "#89b4fa",
			green = "#a6e3a1",
			last = "#C2C1FF",
			catp = "#F5B2E0",
			dup = "#ba5370",
			memory = "#b4befe",
			black = "#000000",
		}

		local theme = {
			fill = { bg = colors.bg, fg = colors.fg },
			head = { fg = colors.blue, bg = colors.bg },
			current_tab = { fg = colors.bg, bg = colors.blue, style = "bold" },
			tab = { fg = "#7f849c", bg = colors.fg_dim, style = "italic" },
			-- 🌟 Göstergenin içindeki yazı ve okları renklendiren tema kuralı
			indicator_text = { fg = colors.red, bg = colors.fg_dim, style = "bold" },
			win = { fg = colors.fg, bg = colors.bg },
			tail = { fg = colors.blue, bg = colors.bg },
			custom = { bg = colors.bg, fg = colors.red },
			custom3 = { bg = colors.last, fg = colors.bg },
			custom2 = { bg = colors.red, fg = colors.bg, style = "bold" },
			custom4 = { bg = colors.catp, fg = colors.bg, style = "bold" },
			custom5 = { fg = colors.fg, bg = colors.fg_dim2, style = "italic" },
			gitcolor = { fg = "#131317", bg = colors.green, style = "bold" },
			memcolor = { fg = colors.bg, bg = colors.memory, style = "italic" },
			pathcolor = { fg = colors.bg, bg = colors.mauve, style = "bold" },
		}

		local mem_cache = { value = "", last_time = 0 }

		local function get_memory()
			local now = os.time()
			if now - mem_cache.last_time < 7 then -- 7 seconds
				return mem_cache.value
			end
			mem_cache.last_time = now

			local file = io.open("/proc/meminfo", "r")
			if not file then
				mem_cache.value = ""
				return mem_cache.value
			end
			local total, available
			for line in file:lines() do
				local key, val = line:match("(%w+):%s+(%d+)")
				if key == "MemTotal" then
					total = tonumber(val)
				end
				if key == "MemAvailable" then
					available = tonumber(val)
				end
				if total and available then
					break
				end
			end
			file:close()
			if not total or not available then
				mem_cache.value = ""
				return mem_cache.value
			end

			local used_gb = string.format("%.1f", (total - available) / 1024 / 1024)
			mem_cache.value = "󰍛 " .. used_gb .. "GB"
			return mem_cache.value
		end

		require("tabby").setup({
			line = function(line)
				return {
					{
						{ "  ", hl = theme.custom4 },
						line.sep("", theme.custom4, theme.fill),
					},
					{
						line.sep("", theme.memcolor, theme.fill),
						{ " " .. get_memory() .. " ", hl = theme.memcolor },
						line.sep("", theme.memcolor, theme.fill),
					},

					{
						line.sep("", theme.pathcolor, theme.fill),
						{ " 󰣞 " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":t") .. " ", hl = theme.pathcolor },
						line.sep("", theme.pathcolor, theme.fill),
					},

					line.truncate_point(),

					line.spacer(),

					(function()
						local all_tabs = vim.api.nvim_list_tabpages()
						local total = #all_tabs
						local current_tabid = vim.api.nvim_get_current_tabpage()

						local tab_idx = {}
						for i, tid in ipairs(all_tabs) do
							tab_idx[tid] = i
						end
						local current_idx = tab_idx[current_tabid] or 1

						local dup_counts = buf_tab_count()

						-- bir tabın kapladığı görsel genişliği (kolon) ölçer
						local function tab_width(tabid)
							local w = vim.fn.strdisplaywidth(tab_name.get(tabid))
							w = w + 2 -- iki separator
							w = w + 2 -- margin (her iki yanda birer boşluk)
							w = w + 1 -- jump_key
							w = w + 3 -- file_icon + arasındaki boşluklar

							for _, wn in ipairs(vim.api.nvim_tabpage_list_wins(tabid)) do
								if vim.bo[vim.api.nvim_win_get_buf(wn)].modified then
									w = w + 2
									break
								end
							end
							if is_duplicated(tabid, dup_counts) then
								w = w + 2 -- duplike ikonu
							end
							return w
						end

						-- tablara kalan gerçek bütçe hesabı
						local total_cols = vim.o.columns
						local left_fixed = vim.fn.strdisplaywidth(
							"   " .. get_memory() .. "  󰣞 " .. vim.fn.fnamemodify(vim.fn.getcwd(), ":t") .. "  "
						) + 12

						-- DİNAMİK SAĞ BOŞLUK HESAPLAMASI (SPLIT PENCERELER İÇİN)
						local dynamic_right_reserve = 0
						for _, wid in ipairs(vim.api.nvim_tabpage_list_wins(current_tabid)) do
							if not is_hidden_win(wid) then
								local buf = vim.api.nvim_win_get_buf(wid)
								local buf_name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
								if buf_name == "" then
									buf_name = "[No Name]"
								end
								dynamic_right_reserve = dynamic_right_reserve + vim.fn.strdisplaywidth(buf_name) + 10
							end
						end
						dynamic_right_reserve = dynamic_right_reserve + 10

						-- her tabın genişliği tek seferde
						local widths, all_width = {}, 0
						for i, tid in ipairs(all_tabs) do
							widths[i] = tab_width(tid)
							all_width = all_width + widths[i]
						end

						local budget = total_cols - left_fixed - dynamic_right_reserve
						if all_width > budget then
							budget = budget - 14 -- taşma varsa iki gösterge için yer ayır (~7 kolon x2)
						end
						if budget < 20 then
							budget = 20
						end

						-- aktif tabtan başlayıp iki yöne genişleyerek pencereyi kur
						local start_idx, end_idx = current_idx, current_idx
						local used = widths[current_idx]

						local expand = true
						while expand do
							expand = false
							-- sağa genişlet
							if end_idx < total and used + widths[end_idx + 1] <= budget then
								end_idx = end_idx + 1
								used = used + widths[end_idx]
								expand = true
							end
							-- sola genişlet
							if start_idx > 1 and used + widths[start_idx - 1] <= budget then
								start_idx = start_idx - 1
								used = used + widths[start_idx]
								expand = true
							end
						end

						-- 🌟 GÖSTERGELER
						local left_indicator = start_idx > 1
								and {
									line.sep("", theme.tab, theme.fill),
									{ "◀ " .. (start_idx - 1) .. "", hl = theme.indicator_text },
									line.sep("", theme.tab, theme.fill),
									hl = theme.tab,
									margin = " ",
								}
							or ""

						local right_indicator = end_idx < total
								and {
									line.sep("", theme.tab, theme.fill),
									{ "" .. (total - end_idx) .. " ▶", hl = theme.indicator_text },
									line.sep("", theme.tab, theme.fill),
									hl = theme.tab,
									margin = " ",
								}
							or ""

						-- 🌟 GÖSTERGELER
						-- local left_indicator = ""
						-- if start_idx > 1 then
						-- 	left_indicator = {
						-- 		line.sep("", theme.tab, theme.fill),
						-- 		{ "◀ " .. (start_idx - 1) .. "", hl = theme.indicator_text },
						-- 		line.sep("", theme.tab, theme.fill),
						-- 		hl = theme.tab,
						-- 		margin = " ",
						-- 	}
						-- end
						--
						-- local right_indicator = ""
						-- if end_idx < total then
						-- 	right_indicator = {
						-- 		line.sep("", theme.tab, theme.fill),
						-- 		{ "" .. (total - end_idx) .. " ▶", hl = theme.indicator_text },
						-- 		line.sep("", theme.tab, theme.fill),
						-- 		hl = theme.tab,
						-- 		margin = " ",
						-- 	}
						-- end

						-- TABLARI LİSTELE
						local rendered_tabs = line.tabs().foreach(function(tab)
							local idx = tab_idx[tab.id] or 1

							if idx < start_idx or idx > end_idx then
								return ""
							end

							local hl = tab.is_current() and theme.current_tab or theme.tab
							local wins = vim.api.nvim_tabpage_list_wins(tab.id)

							local modified = false
							for _, w in ipairs(wins) do
								if vim.bo[vim.api.nvim_win_get_buf(w)].modified then
									modified = true
									break
								end
							end

							local duplicated = is_duplicated(tab.id, dup_counts)

							local clean_tab_name = tab_name.get(tab.id)

							return {
								line.sep("", hl, theme.fill),
								tab.jump_key(),
								tab.current_win().file_icon(),
								clean_tab_name,
								modified and {
									" ",
									hl = { fg = tab.is_current() and colors.bg or colors.blue, bg = hl.bg },
								} or "",
								duplicated and { " 󰆑", hl = { fg = colors.dup, bg = hl.bg } } or "",
								line.sep("", hl, theme.fill),
								hl = hl,
								margin = " ",
							}
						end)

						return {
							left_indicator,
							rendered_tabs,
							right_indicator,
						}
					end)(),

					line.spacer(),

					line.truncate_point(),
					line.wins_in_tab(line.api.get_current_tab()).foreach(function(win)
						if is_hidden_win(win.id) then
							return ""
						end

						local win_hl = win.is_current() and theme.custom2 or theme.custom5

						return {
							{
								line.sep("", win_hl, theme.fill),
								win.file_icon(),
								win.buf_name(),
								line.sep("", win_hl, theme.fill),
								hl = win_hl,
								margin = " ",
							},
						}
					end),

					{
						line.sep("", theme.custom3, theme.fill),
						{ "  ", hl = theme.custom3 },
					},
					hl = theme.fill,
				}
			end,

			option = {
				tab_name = {
					name_fallback = function(tabid)
						local win = vim.api.nvim_tabpage_get_win(tabid)
						if is_hidden_win(win) then
							for _, w in ipairs(vim.api.nvim_tabpage_list_wins(tabid)) do
								if not is_hidden_win(w) then
									win = w
									break
								end
							end
						end
						local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
						if name == "" then
							return "[No Name]"
						end
						return vim.fn.fnamemodify(name, ":t")
					end,
				},
				buf_name = {
					mode = "tail",
				},
			},
		})

		vim.keymap.set("n", "<leader>tj", "<Cmd>Tabby jump_to_tab<CR>", { desc = "Jump to tab" })

		vim.keymap.set("n", "<leader>tr", function()
			local name = vim.fn.input("Tab name (empty to reset): ")
			vim.cmd("Tabby rename_tab " .. name)
		end, { desc = "Rename tab" })
	end,
}
