hl.config({
    input = {
        kb_layout = "es",
        numlock_by_default = true,
        touchpad = {
            natural_scroll = false,
        },
    },
    decoration = {
        blur = {
            enabled = false,
        },
        shadow = {
            enabled = false,
        },
        glow = {
            enabled = false,
        },
    },
    animations = {
        enabled = true,
    },
    misc = {
        focus_on_activate = true,
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },
})

hl.curve("linear", { type = "bezier", points = { {0, 0}, {1, 1} } })

hl.animation({ leaf = "windows", enabled = true, speed = 0.1, bezier = "linear", style = "slide" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 0.1, bezier = "linear", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 0.1, bezier = "linear", style = "popin 90%" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 0.1, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fade", enabled = true, speed = 0.1, bezier = "linear" })
hl.animation({ leaf = "layers", enabled = true, speed = 0.1, bezier = "linear", style = "fade" })
