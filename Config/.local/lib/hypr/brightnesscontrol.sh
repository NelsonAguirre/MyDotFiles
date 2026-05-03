#!/usr/bin/env bash
# ==============================================================================
# brightnesscontrol.sh
# ==============================================================================
# Controls display brightness using brightnessctl and sends desktop notifications.
#
# Dependencies:
#   - brightnessctl   (required)   Package: brightnessctl
#   - notify-send     (optional)   Package: libnotify / libnotify-bin
#
# Environment Variables:
#   BRIGHTNESS_STEPS  Step size for brightness changes (default: 5)
#
# Usage:
#   brightnesscontrol.sh <action> [step]
#
# Actions:
#   i, -i   Increase brightness
#   d, -d   Decrease brightness
#
# Examples:
#   brightnesscontrol.sh i 10   # Increase by 10%
#   brightnesscontrol.sh d      # Decrease by default step (5%)
#   brightnesscontrol.sh i      # Increase by default step (5%)
#
# Hyprland keybind example (in hyprland.conf):
#   bind = , XF86MonBrightnessUp,   exec, ~/.local/lib/hypr/brightnesscontrol.sh i
#   bind = , XF86MonBrightnessDown, exec, ~/.local/lib/hypr/brightnesscontrol.sh d
# ==============================================================================

# --- Display usage help and available options ---
print_error() {
    local cmd
    cmd=$(basename "$0")
    cat << EOF
    "$cmd" <action> [step]
    ...valid actions are...
        i -- <i>ncrease brightness [+5%]
        d -- <d>ecrease brightness [-5%]

    Example:
        "$cmd" i 10    # Increase brightness by 10%
        "$cmd" d       # Decrease brightness by default step (5%)
EOF
}

# --- Send desktop notification with current brightness level ---
# Reads current brightness via brightnessctl, builds a simple progress bar,
# and sends a notification. Safe to run even without notify-send installed.
send_notification() {
    # Extract current brightness percentage (e.g., "72")
    brightness=$(brightnessctl info | grep -oP "(?<=\()\d+(?=%)" | cat)

    # Build a simple text progress bar (one dot per 15% of brightness)
    bar=$(seq -s "." $((brightness / 15)) | sed 's/[0-9]//g')

    # Send notification:
    #   -a  Application name
    #   -r  Replace previous notification with same ID (prevents stacking)
    #   -t  Timeout in milliseconds (800ms = auto-dismiss)
    notify-send -a "Brightness" -r 7 -t 800 "$brightness$bar" "Display Brightness" 2>/dev/null
}

# --- Get current brightness as a plain integer (no % sign) ---
get_brightness() {
    brightnessctl -m | grep -o '[0-9]\+%' | head -c-2
}

# --- Determine step size ---
# Priority: CLI argument ($2) > environment variable > default (5)
step=${BRIGHTNESS_STEPS:-5}
step="${2:-$step}"

# --- Execute brightness change based on action ---
case $1 in
    i | -i)
        # Use finer step (1%) when brightness is very low (<10%) for better control
        [[ $(get_brightness) -lt 10 ]] && step=1

        # Increase brightness by step%
        brightnessctl set +"$step"%

        send_notification
        ;;

    d | -d)
        # Use finer step (1%) when brightness is very low (<=10%)
        [[ $(get_brightness) -le 10 ]] && step=1

        # Prevent turning brightness off completely
        if [[ $(get_brightness) -le 1 ]]; then
            # Set minimum brightness instead of decreasing
            brightnessctl set "$step"%
        else
            # Decrease brightness by step%
            brightnessctl set "$step"%-
        fi

        send_notification
        ;;

    *)
        # Unknown action: show usage help
        print_error
        ;;
esac
