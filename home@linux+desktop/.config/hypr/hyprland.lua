---@diagnostic disable: undefined-global

require("visuals")
require("io")
require("binds")

hl.monitor({
	output = "HDMI-A-1",
	mode = "1920x1080@75",
	position = "auto-left",
})

hl.monitor({
	output = "DP-1",
	mode = "2560x1440@240",
	position = "auto-right",
	vrr = 1,
})

hl.config({
	input = {
		kb_layout = "us,ru",
		kb_variant = "",
		kb_model = "",
		kb_options = "grp:alt_shift_toggle",
		kb_rules = "",

		follow_mouse = 1,

		sensitivity = 0,

		repeat_rate = 50,
		repeat_delay = 300,
		resolve_binds_by_sym = true,
	},
})

hl.on("hyprland.start", function()
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("qs -d")
	hl.exec_cmd("mako")
end)

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

hl.config({
	master = {
		new_status = "master",
	},

	dwindle = {
		preserve_split = true,
	},

	general = {
		resize_on_border = true,

		allow_tearing = true,

		layout = "dwindle",
	},

	scrolling = {
		fullscreen_on_one_column = true,
	},

	layers = {
		allow_new_top_layers_over_existing_fullscreen = true,
	},
})

local suppressMaximizeRule = hl.window_rule({
	name = "suppress-maximize-events",
	match = { class = ".*" },

	suppress_event = "maximize",
})

hl.window_rule({
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},

	no_focus = true,
})

hl.window_rule({
	name = "move-hyprland-run",
	match = { class = "hyprland-run" },

	move = "20 monitor_h-120",
	float = true,
})
