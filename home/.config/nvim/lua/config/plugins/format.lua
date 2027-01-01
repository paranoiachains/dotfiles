require("conform").setup({
	formatters = {
		["clang-format"] = {
			append_args = {
				"--style={BasedOnStyle: LLVM, IndentWidth: 4, TabWidth: 4, UseTab: Never}",
			},
		},

		["shfmt"] = {
			append_args = function(_, ctx)
				if ctx.ft == "bash" then
					return { "-ln", "bash" }
				elseif ctx.ft == "zsh" then
					return { "-ln", "zsh" }
				end

				return {}
			end,
		},
	},

	formatters_by_ft = {
		lua = { "stylua" },
		rust = { "rustfmt" },
		c = { "clang-format" },
		cpp = { "clang-format" },
		python = { "ruff" },
		bash = { "shfmt" },
		sh = { "shfmt" },
		zsh = { "shfmt" },
		css = { "prettierd" },
		html = { "prettierd" },
		json = { "biome" },
		jsonc = { "biome" },
		javascript = { "biome" },
		javascriptreact = { "biome" },
		typescript = { "biome" },
		typescriptreact = { "biome" },
		toml = { "tombi" },
		swift = { "swift_format" },
		go = { "gofmt" },
		["_"] = { "trim_whitespace" },
	},
})
