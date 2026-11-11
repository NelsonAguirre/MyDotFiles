local home = os.getenv("HOME")

hl.on("hyprland.start", function()
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd(home .. "/.local/lib/hypr/waybar.sh")
    hl.exec_cmd(home .. "/.local/lib/hypr/waybar_auto_hide")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=hyprland")
    hl.exec_cmd("/usr/lib/xdg-desktop-portal-hyprland")
end)
