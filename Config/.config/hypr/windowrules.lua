hl.window_rule({ match = { class = "^(.*celluloid.*)$|^(.*mpv.*)$|^(.*vlc.*)$" }, idle_inhibit = "fullscreen" })
hl.window_rule({ match = { class = "^(.*LibreWolf.*)$|^(.*floorp.*)$|^(.*brave-browser.*)$|^(.*firefox.*)$|^(.*chromium.*)$|^(.*zen.*)$|^(.*vivaldi.*)$" }, idle_inhibit = "fullscreen" })

hl.window_rule({
    name = "hyde_picture_in_picture",
    match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" },
    tag = "+picture-in-picture",
    float = true,
    keep_aspect_ratio = true,
    move = "(monitor_w*0.73) (monitor_h*0.72)",
    size = "(monitor_w*0.25) (monitor_h*0.25)",
    pin = true,
})

hl.window_rule({
    match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" },
    tag = "+hyde_picture_in_picture",
})

hl.window_rule({ match = { class = "^(kitty)$" }, opacity = "0.90 0.80 1" })
hl.window_rule({ match = { class = "^(mpv)$" }, opacity = "1 1 1" })
hl.window_rule({ match = { class = "^(obsidian)$" }, opacity = "0.99 0.95 1" })
hl.window_rule({ match = { class = "^(sioyek)$" }, opacity = "1.00 0.85 1" })
hl.window_rule({ match = { class = "^(zen)$" }, opacity = "0.94 0.90 1" })
hl.window_rule({ match = { class = "^(anki)$" }, opacity = "0.94 0.90 1" })
hl.window_rule({ match = { class = "^(brave-browser)$" }, opacity = "0.90 0.90 1" })
hl.window_rule({ match = { class = "^(qt5ct)$" }, opacity = "0.80 0.80 1" })
hl.window_rule({ match = { class = "^(qt6ct)$" }, opacity = "0.80 0.80 1" })
hl.window_rule({ match = { class = "^(kvantummanager)$" }, opacity = "0.80 0.80 1" })
hl.window_rule({ match = { class = "^(org.pulseaudio.pavucontrol)$" }, opacity = "0.80 0.70 1" })
hl.window_rule({ match = { class = "^(blueman-manager)$" }, opacity = "0.80 0.70 1" })
hl.window_rule({ match = { class = "^(nm-applet)$" }, opacity = "0.80 0.70 1" })
hl.window_rule({ match = { class = "^(nm-connection-editor)$" }, opacity = "0.80 0.70 1" })
hl.window_rule({ match = { class = "^(org.kde.polkit-kde-authentication-agent-1)$" }, opacity = "0.80 0.70 1" })
hl.window_rule({ match = { class = "^(polkit-gnome-authentication-agent-1)$" }, opacity = "0.80 0.70 1" })
hl.window_rule({ match = { class = "^(org.freedesktop.impl.portal.desktop.gtk)$" }, opacity = "0.80 0.70 1" })
hl.window_rule({ match = { class = "^(org.freedesktop.impl.portal.desktop.hyprland)$" }, opacity = "0.80 0.70 1" })

hl.window_rule({ match = { class = "^(com.github.rafostar.Clapper)$" }, opacity = "0.90 0.90" })
hl.window_rule({ match = { class = "^(com.github.tchx84.Flatseal)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(com.obsproject.Studio)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(gnome-boxes)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(vesktop)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(discord)$" }, opacity = "1 1" })
hl.window_rule({ match = { class = "^(WebCord)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(ArmCord)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(app.drey.Warp)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(net.davidotek.pupgui2)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(yad)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(Signal)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(io.github.alainm23.planify)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(io.gitlab.theevilskeleton.Upscaler)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(com.github.unrud.VideoDownloader)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(io.gitlab.adhami3310.Impression)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(io.missioncenter.MissionCenter)$" }, opacity = "0.80 0.80" })
hl.window_rule({ match = { class = "^(io.github.flattool.Warehouse)$" }, opacity = "0.80 0.80" })

hl.window_rule({ match = { class = "^(Signal)$" }, float = true })
hl.window_rule({ match = { class = "^(com.github.rafostar.Clapper)$" }, float = true })
hl.window_rule({ match = { class = "^(app.drey.Warp)$" }, float = true })
hl.window_rule({ match = { class = "^(net.davidotek.pupgui2)$" }, float = true })
hl.window_rule({ match = { class = "^(yad)$" }, float = true })
hl.window_rule({ match = { class = "^(eog)$" }, float = true })
hl.window_rule({ match = { class = "^(io.github.alainm23.planify)$" }, float = true })
hl.window_rule({ match = { class = "^(io.gitlab.theevilskeleton.Upscaler)$" }, float = true })
hl.window_rule({ match = { class = "^(com.github.unrud.VideoDownloader)$" }, float = true })
hl.window_rule({ match = { class = "^(io.gitlab.adhami3310.Impression)$" }, float = true })
hl.window_rule({ match = { class = "^(io.missioncenter.MissionCenter)$" }, float = true })

hl.window_rule({
    match = { class = "^(.*jetbrains.*)$", title = "^(win[0-9]+)$" },
    no_initial_focus = true,
})

hl.window_rule({
    match = { class = "^(Zotero)$", title = "^(Quick Format Citation|Progress|Citation Dialog)$" },
    float = true,
    center = true,
    size = "400 300",
    pin = true,
})

hl.layer_rule({ match = { namespace = "rofi" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "notifications" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "swaync-notification-window" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "swaync-control-center" }, blur = true, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "logout_dialog" }, blur = true })
