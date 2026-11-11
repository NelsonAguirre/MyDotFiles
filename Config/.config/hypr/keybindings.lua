local mainMod = "SUPER"
local scrPath = "~/.local/lib/hypr"

local hint_actions = {}

local function hint_bind(keys, action, opts)
    local bind = hl.bind(keys, action, opts)
    if bind then
        local token = tostring(bind.modmask) .. ":" .. bind.key
        hint_actions[token] = { action = action, description = (opts and opts.description) or keys }
    end
    return bind
end

function hyde_hint_run(token)
    local entry = hint_actions[tostring(token)]
    if entry then
        if type(entry.action) == "function" then
            entry.action()
        else
            hl.dispatch(entry.action)
        end
    end
    return hl.dsp.no_op()
end

local function resize_active(x, y)
    hl.dispatch(hl.dsp.window.resize({ x = x, y = y, relative = true }))
end

local function move_active(direction, x, y)
    local win = hl.get_active_window()
    if win and win.floating then
        hl.dispatch(hl.dsp.window.move({ x = x, y = y, relative = true }))
    else
        hl.dispatch(hl.dsp.window.move({ direction = direction }))
    end
end

hint_bind(mainMod .. " + Q", hl.dsp.exec_cmd(scrPath .. "/dontkillsteam.sh"), { description = "[Window Management] close focused window" })
hint_bind(mainMod .. " + Delete", hl.dsp.exit(), { description = "[Window Management] kill hyprland session" })
hint_bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }), { description = "[Window Management] Toggle floating" })
hint_bind(mainMod .. " + P", hl.dsp.window.pseudo(), { description = "[Window Management] Toogle Pseudo" })
hint_bind(mainMod .. " + G", hl.dsp.group.toggle(), { description = "[Window Management] toggle group" })
hint_bind(mainMod .. " + F", hl.dsp.window.fullscreen(), { description = "[Window Management] toggle fullscreen" })
hint_bind("CTRL + ALT + L", hl.dsp.exec_cmd("hyprlock"), { description = "[Window Management] lock screen" })
hint_bind("CTRL + ALT + Delete", hl.dsp.exec_cmd("wlogout"), { description = "[Window Management] logout menu" })
hint_bind("Alt_R + W", hl.dsp.exec_cmd("hyde-shell waybar --hide"), { description = "[Window Management] toggle waybar and reload config" })
hint_bind("Alt_R + Control_R", hl.dsp.exec_cmd("killall waybar || waybar"), { description = "[Window Management] toggle waybar" })

hint_bind(mainMod .. " + ALT + H", hl.dsp.group.prev(), { description = "[Window Management|Group Navigation] change active group backwards" })
hint_bind(mainMod .. " + ALT + L", hl.dsp.group.next(), { description = "[Window Management|Group Navigation] change active group forwards" })

hint_bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }), { description = "[Window Management|Change focus] focus left" })
hint_bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), { description = "[Window Management|Change focus] focus right" })
hint_bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }), { description = "[Window Management|Change focus] focus up" })
hint_bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }), { description = "[Window Management|Change focus] focus down" })
hint_bind("ALT + Tab", hl.dsp.window.cycle_next(), { description = "[Window Management|Change focus] Cycle focus" })

hint_bind(mainMod .. " + CTRL + L", function() resize_active(30, 0) end, { repeating = true, description = "[Window Management|Resize Active Window] resize window right" })
hint_bind(mainMod .. " + CTRL + H", function() resize_active(-30, 0) end, { repeating = true, description = "[Window Management|Resize Active Window] resize window left" })
hint_bind(mainMod .. " + CTRL + K", function() resize_active(0, -30) end, { repeating = true, description = "[Window Management|Resize Active Window] resize window up" })
hint_bind(mainMod .. " + CTRL + J", function() resize_active(0, 30) end, { repeating = true, description = "[Window Management|Resize Active Window] resize window down" })

hint_bind(mainMod .. " + SHIFT + H", function() move_active("left", -30, 0) end, { repeating = true, description = "Move active window to the left" })
hint_bind(mainMod .. " + SHIFT + L", function() move_active("right", 30, 0) end, { repeating = true, description = "Move active window to the right" })
hint_bind(mainMod .. " + SHIFT + K", function() move_active("up", 0, -30) end, { repeating = true, description = "Move active window up" })
hint_bind(mainMod .. " + SHIFT + J", function() move_active("down", 0, 30) end, { repeating = true, description = "Move active window down" })

hint_bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "[Window Management|Move & Resize with mouse] hold to move window" })
hint_bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "[Window Management|Move & Resize with mouse] hold to resize window" })
hint_bind(mainMod .. " + Z", hl.dsp.window.drag(), { mouse = true, description = "[Window Management|Move & Resize with mouse] hold to move window" })
hint_bind(mainMod .. " + X", hl.dsp.window.resize(), { mouse = true, description = "[Window Management|Move & Resize with mouse] hold to resize window" })

hint_bind(mainMod .. " + S", hl.dsp.layout("togglesplit"), { description = "[Window Management] toggle split" })

hint_bind(mainMod .. " + Return", hl.dsp.exec_cmd("kitty"), { description = "[Launcher|Apps] terminal emulator" })
hint_bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd("kitty", {
    float = true,
    move = "(monitor_w*0.20) (monitor_h*0.05)",
    size = "(monitor_w*0.60) (monitor_h*0.60)",
}), { description = "[Launcher|Apps] dropdown terminal" })
hint_bind(mainMod .. " + E", hl.dsp.exec_cmd("kitty ranger"), { description = "[Launcher|Apps] file explorer" })
hint_bind(mainMod .. " + C", hl.dsp.exec_cmd("nvim"), { description = "[Launcher|Apps] text editor" })
hint_bind(mainMod .. " + B", hl.dsp.exec_cmd("zen-browser"), { description = "[Launcher|Apps] web browser" })
hint_bind(mainMod .. " + O", hl.dsp.exec_cmd("obsidian"), { description = "[Launcher|Apps] Obsidian" })

hint_bind(mainMod .. " + D", hl.dsp.exec_cmd("pkill -x rofi || " .. scrPath .. "/rofilaunch.sh d"), { description = "[Launcher|Rofi menus] application finder" })
hint_bind(mainMod .. " + Tab", hl.dsp.exec_cmd("pkill -x rofi || " .. scrPath .. "/rofilaunch.sh w"), { description = "[Launcher|Rofi menus] window switcher" })
hint_bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("pkill -x rofi || " .. scrPath .. "/rofilaunch.sh f"), { description = "[Launcher|Rofi menus] file finder" })
hint_bind("CTRL + ALT + H", hl.dsp.exec_cmd("pkill -x rofi || " .. scrPath .. "/keybinds_hint.sh c"), { description = "[Launcher|Rofi menus] keybindings hint" })
hint_bind(mainMod .. " + CTRL + V", hl.dsp.exec_cmd("pkill -x rofi || " .. scrPath .. "/cliphist.sh -c"), { description = "[Launcher|Rofi menus] clipboard" })
hint_bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd("pkill -x rofi || " .. scrPath .. "/cliphist.sh"), { description = "[Launcher|Rofi menus] clipboard manager" })
hint_bind("ALT + SHIFT + P", hl.dsp.exec_cmd(scrPath .. "/copy-password.sh"), { description = "[Launcher|Rofi menus] Select password" })

hint_bind("F10", hl.dsp.exec_cmd(scrPath .. "/volumecontrol.sh -o m"), { locked = true, description = "[Hardware Controls|Audio] toggle mute output" })
hint_bind("XF86AudioMute", hl.dsp.exec_cmd(scrPath .. "/volumecontrol.sh -o m"), { locked = true, description = "[Hardware Controls|Audio] toggle mute output" })
hint_bind("F11", hl.dsp.exec_cmd(scrPath .. "/volumecontrol.sh -o d"), { locked = true, repeating = true, description = "[Hardware Controls|Audio] decrease volume" })
hint_bind("F12", hl.dsp.exec_cmd(scrPath .. "/volumecontrol.sh -o i"), { locked = true, repeating = true, description = "[Hardware Controls|Audio] increase volume" })
hint_bind("XF86AudioMicMute", hl.dsp.exec_cmd(scrPath .. "/volumecontrol.sh -i m"), { locked = true, description = "[Hardware Controls|Audio] un/mute microphone" })
hint_bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(scrPath .. "/volumecontrol.sh -o d"), { locked = true, repeating = true, description = "[Hardware Controls|Audio] decrease volume" })
hint_bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(scrPath .. "/volumecontrol.sh -o i"), { locked = true, repeating = true, description = "[Hardware Controls|Audio] increase volume" })

hint_bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "[Hardware Controls|Media] play media" })
hint_bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "[Hardware Controls|Media] pause media" })
hint_bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "[Hardware Controls|Media] next media" })
hint_bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "[Hardware Controls|Media] previous media" })

hint_bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(scrPath .. "/brightnesscontrol.sh i"), { locked = true, repeating = true, description = "[Hardware Controls|Brightness] increase brightness" })
hint_bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(scrPath .. "/brightnesscontrol.sh d"), { locked = true, repeating = true, description = "[Hardware Controls|Brightness] decrease brightness" })

hint_bind(mainMod .. " + ALT + P", hl.dsp.exec_cmd(scrPath .. "/screenshot.sh s"), { description = "[Capture & Recording] snip screen" })
hint_bind(mainMod .. " + CTRL + P", hl.dsp.exec_cmd(scrPath .. "/screenshot.sh sf"), { description = "[Capture & Recording] freeze and snip screen" })
hint_bind("Print", hl.dsp.exec_cmd(scrPath .. "/screenshot.sh p"), { locked = true, description = "[Capture & Recording] print all monitors" })
hint_bind(mainMod .. " + I", hl.dsp.exec_cmd(scrPath .. "/screenshot.sh sc"), { description = "[Capture & Recording] screenshot + OCR" })
hint_bind(mainMod .. " + R", hl.dsp.exec_cmd(scrPath .. "/screenrecord.sh screen --copy-path"), { description = "[Capture & Recording] record full screen with system audio" })
hint_bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd(scrPath .. "/screenrecord.sh area --copy-path"), { description = "[Capture & Recording] record area with system audio" })
hint_bind(mainMod .. " + ALT + R", hl.dsp.exec_cmd(scrPath .. "/screenrecord.sh screen-mic --copy-path"), { description = "[Capture & Recording] record full screen with microphone" })
hint_bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd(scrPath .. "/screenrecord.sh area-mic --copy-path"), { description = "[Capture & Recording] record area with microphone" })
hint_bind(mainMod .. " + CTRL + E", hl.dsp.exec_cmd(scrPath .. '/screenrecord.sh area --save-dir "/home/nelson/Voults/Languages/English/07-Attachments"'), { description = "[Capture & Recording] record area to English attachments" })
hint_bind(mainMod .. " + CTRL + G", hl.dsp.exec_cmd(scrPath .. '/screenrecord.sh area --save-dir "/home/nelson/Voults/Languages/Deutsch/07-Attachments"'), { description = "[Capture & Recording] record area to Deutsch attachments" })
hint_bind(mainMod .. " + ALT + A", hl.dsp.exec_cmd(scrPath .. "/audiorecord.sh --copy-path"), { description = "[Capture & Recording] record system audio" })
hint_bind(mainMod .. " + ALT + E", hl.dsp.exec_cmd(scrPath .. '/audiorecord.sh --save-dir "/home/nelson/Voults/Languages/English/07-Attachments"'), { description = "[Capture & Recording] record system audio to English attachments" })
hint_bind(mainMod .. " + ALT + G", hl.dsp.exec_cmd(scrPath .. '/audiorecord.sh --save-dir "/home/nelson/Voults/Languages/Deutsch/07-Attachments"'), { description = "[Capture & Recording] record system audio to Deutsch attachments" })

hint_bind(mainMod .. " + 1", hl.dsp.focus({ workspace = 1 }), { description = "[Workspaces|Navigation] navigate to workspace 1" })
hint_bind(mainMod .. " + 2", hl.dsp.focus({ workspace = 2 }), { description = "[Workspaces|Navigation] navigate to workspace 2" })
hint_bind(mainMod .. " + 3", hl.dsp.focus({ workspace = 3 }), { description = "[Workspaces|Navigation] navigate to workspace 3" })
hint_bind(mainMod .. " + 4", hl.dsp.focus({ workspace = 4 }), { description = "[Workspaces|Navigation] navigate to workspace 4" })
hint_bind(mainMod .. " + 5", hl.dsp.focus({ workspace = 5 }), { description = "[Workspaces|Navigation] navigate to workspace 5" })
hint_bind(mainMod .. " + 6", hl.dsp.focus({ workspace = 6 }), { description = "[Workspaces|Navigation] navigate to workspace 6" })
hint_bind(mainMod .. " + 7", hl.dsp.focus({ workspace = 7 }), { description = "[Workspaces|Navigation] navigate to workspace 7" })
hint_bind(mainMod .. " + 8", hl.dsp.focus({ workspace = 8 }), { description = "[Workspaces|Navigation] navigate to workspace 8" })
hint_bind(mainMod .. " + 9", hl.dsp.focus({ workspace = 9 }), { description = "[Workspaces|Navigation] navigate to workspace 9" })
hint_bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }), { description = "[Workspaces|Navigation] navigate to workspace 10" })

hint_bind(mainMod .. " + CTRL + Right", hl.dsp.focus({ workspace = "r+1" }), { description = "[Workspaces|Navigation|Relative workspace] change active workspace forwards" })
hint_bind(mainMod .. " + CTRL + Left", hl.dsp.focus({ workspace = "r-1" }), { description = "[Workspaces|Navigation|Relative workspace] change active workspace backwards" })

hint_bind(mainMod .. " + CTRL + Down", hl.dsp.focus({ workspace = "empty" }), { description = "[Workspaces|Navigation] navigate to the nearest empty workspace" })

hint_bind(mainMod .. " + SHIFT + 1", hl.dsp.window.move({ workspace = 1 }), { description = "[Workspaces|Move window to workspace] move to workspace 1" })
hint_bind(mainMod .. " + SHIFT + 2", hl.dsp.window.move({ workspace = 2 }), { description = "[Workspaces|Move window to workspace] move to workspace 2" })
hint_bind(mainMod .. " + SHIFT + 3", hl.dsp.window.move({ workspace = 3 }), { description = "[Workspaces|Move window to workspace] move to workspace 3" })
hint_bind(mainMod .. " + SHIFT + 4", hl.dsp.window.move({ workspace = 4 }), { description = "[Workspaces|Move window to workspace] move to workspace 4" })
hint_bind(mainMod .. " + SHIFT + 5", hl.dsp.window.move({ workspace = 5 }), { description = "[Workspaces|Move window to workspace] move to workspace 5" })
hint_bind(mainMod .. " + SHIFT + 6", hl.dsp.window.move({ workspace = 6 }), { description = "[Workspaces|Move window to workspace] move to workspace 6" })
hint_bind(mainMod .. " + SHIFT + 7", hl.dsp.window.move({ workspace = 7 }), { description = "[Workspaces|Move window to workspace] move to workspace 7" })
hint_bind(mainMod .. " + SHIFT + 8", hl.dsp.window.move({ workspace = 8 }), { description = "[Workspaces|Move window to workspace] move to workspace 8" })
hint_bind(mainMod .. " + SHIFT + 9", hl.dsp.window.move({ workspace = 9 }), { description = "[Workspaces|Move window to workspace] move to workspace 9" })
hint_bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }), { description = "[Workspaces|Move window to workspace] move to workspace 10" })

hint_bind(mainMod .. " + CTRL + ALT + Right", hl.dsp.window.move({ workspace = "r+1" }), { description = "[Workspaces] move window to next relative workspace" })
hint_bind(mainMod .. " + CTRL + ALT + Left", hl.dsp.window.move({ workspace = "r-1" }), { description = "[Workspaces] move window to previous relative workspace" })

hint_bind(mainMod .. " + CTRL + ALT + Down", hl.dsp.window.move({ workspace = "empty" }), { description = "[Workspaces] move window to empty workspace" })

hint_bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "[Workspaces|Navigation] next workspace" })
hint_bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "[Workspaces|Navigation] previous workspace" })

hint_bind(mainMod .. " + SHIFT + A", hl.dsp.window.move({ workspace = "special" }), { description = "[Workspaces|Navigation|Special workspace] move to scratchpad" })
hint_bind(mainMod .. " + CTRL + A", hl.dsp.window.move({ workspace = "special", follow = false }), { description = "[Workspaces|Navigation|Special workspace] move to scratchpad (silent)" })
hint_bind(mainMod .. " + A", hl.dsp.workspace.toggle_special("special"), { description = "[Workspaces|Navigation|Special workspace] toggle scratchpad" })

hint_bind(mainMod .. " + ALT + 1", hl.dsp.window.move({ workspace = 1, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 1 (silent)" })
hint_bind(mainMod .. " + ALT + 2", hl.dsp.window.move({ workspace = 2, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 2 (silent)" })
hint_bind(mainMod .. " + ALT + 3", hl.dsp.window.move({ workspace = 3, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 3 (silent)" })
hint_bind(mainMod .. " + ALT + 4", hl.dsp.window.move({ workspace = 4, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 4 (silent)" })
hint_bind(mainMod .. " + ALT + 5", hl.dsp.window.move({ workspace = 5, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 5 (silent)" })
hint_bind(mainMod .. " + ALT + 6", hl.dsp.window.move({ workspace = 6, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 6 (silent)" })
hint_bind(mainMod .. " + ALT + 7", hl.dsp.window.move({ workspace = 7, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 7 (silent)" })
hint_bind(mainMod .. " + ALT + 8", hl.dsp.window.move({ workspace = 8, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 8 (silent)" })
hint_bind(mainMod .. " + ALT + 9", hl.dsp.window.move({ workspace = 9, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 9 (silent)" })
hint_bind(mainMod .. " + ALT + 0", hl.dsp.window.move({ workspace = 10, follow = false }), { description = "[Workspaces|Navigation|Move window silently] move to workspace 10 (silent)" })

hint_bind("SUPER + ALT + S", hl.dsp.exec_cmd("systemctl --user start app-dev.lizardbyte.app.Sunshine.service"), { description = "Sunshine: start service" })
hint_bind("SUPER + ALT + Q", hl.dsp.exec_cmd("systemctl --user stop app-dev.lizardbyte.app.Sunshine.service"), { description = "Sunshine: stop service" })
