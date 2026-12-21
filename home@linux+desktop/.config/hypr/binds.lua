---@diagnostic disable: undefined-global

local terminal = "ghostty"
local browser = "firefox"
local fileManager = "thunar"
local menu = "qs ipc call shell toggleLauncher"
local screenshots = "~/Screenshots"
local mainMod = "SUPER"
local leftKey = "H"
local rightKey = "L"
local downKey = "J"
local upKey = "K"

hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + W", hl.dsp.window.close())
local exitHyprland = "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd(exitHyprland))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd(exitHyprland))
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + G", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.reload_config())
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen())

hl.bind("Print", hl.dsp.exec_cmd("grimshot copy area"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("grimshot save area"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd("grimshot save screen " .. screenshots .. "/$(date +'%Y-%m-%d_%H-%M-%S').png"))

hl.bind(mainMod .. " + " .. leftKey, hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + " .. rightKey, hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + " .. downKey, hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + " .. upKey, hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))

hl.bind(mainMod .. " + SHIFT + " .. leftKey, hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + " .. rightKey, hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + " .. downKey, hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + SHIFT + " .. upKey, hl.dsp.window.move({ direction = "up" }))

for i = 1, 10 do
	local key = i % 10
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mainMod .. " + CTRL + " .. leftKey, hl.dsp.workspace.move({ monitor = "left" }))
hl.bind(mainMod .. " + CTRL + " .. rightKey, hl.dsp.workspace.move({ monitor = "right" }))

hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
