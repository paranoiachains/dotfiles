local M = {}

local gh = function(repo)
	return "https://github.com/" .. repo
end

function M.load_plugins()
	vim.pack.add({
		gh("stevearc/conform.nvim"),

		gh("folke/tokyonight.nvim"),
		gh("nvim-treesitter/nvim-treesitter"),

		gh("nvim-telescope/telescope.nvim"),
		gh("nvim-lua/plenary.nvim"),
		gh("nvim-telescope/telescope-fzf-native.nvim"),
		gh("nvim-telescope/telescope-file-browser.nvim"),

		gh("nvim-mini/mini.surround"),
	}, {
		confirm = false,
	})

	require("config.plugins.format")
	require("config.plugins.theme")
	require("config.plugins.telescope")
	require("config.plugins.mini")
	require("config.plugins.treesitter")
end

return M
