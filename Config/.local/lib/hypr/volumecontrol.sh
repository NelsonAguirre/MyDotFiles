#!/usr/bin/env bash
# ==============================================================================
# volumecontrol.sh
# ==============================================================================
# Controls audio volume using WirePlumber (wpctl) and sends desktop notifications.
#
# Dependencies:
#   - wpctl           (required)   Part of WirePlumber
#   - notify-send     (optional)   Package: libnotify / libnotify-bin
#   - playerctl       (optional)   For per-player volume control
#   - rofi/wofi       (optional)   For device selection UI (-s flag)
#
# Environment Variables:
#   VOLUME_STEPS         Step size for volume changes (default: 5)
#   VOLUME_NOTIFY        Enable/disable notifications (default: true)
#   VOLUME_BOOST         Allow volume boost over 100% (default: false)
#   VOLUME_BOOST_LIMIT   Maximum boost percentage (default: 150)
#
# Usage:
#   volumecontrol.sh [options] <action> [step]
#
# Options:
#   -i    Input device (microphone)
#   -o    Output device (speakers/headphones) [default]
#   -p    Player application (e.g., spotify, firefox)
#   -s    Select output device via menu
#   -t    Toggle to next output device
#   -q    Quiet mode (suppress notifications)
#
# Actions:
#   i     Increase volume
#   d     Decrease volume
#   m     Toggle mute
#
# Examples:
#   volumecontrol.sh -o i 10    # Increase output volume by 10%
#   volumecontrol.sh -i m       # Toggle microphone mute
#   volumecontrol.sh -p spotify d 5  # Decrease Spotify volume by 5%
#   volumecontrol.sh -s         # Open device selection menu
# ==============================================================================

# --- Configuration & Defaults ---
step=${VOLUME_STEPS:-5}
isNotify=${VOLUME_NOTIFY:-true}
isVolumeBoost=${VOLUME_BOOST:-false}
boostLimit=${VOLUME_BOOST_LIMIT:-150}

# --- WPCTL target aliases ---
# These are automatically resolved by WirePlumber
SINK="@DEFAULT_AUDIO_SINK@"
SOURCE="@DEFAULT_AUDIO_SOURCE@"

# --- Print usage help ---
print_usage() {
    cat << EOF
    $(basename "$0") [options] <action> [step]

    Options:
        -i    Input device
        -o    Output device
        -p    Player app
        -s    Select output device
        -t    Toggle output device
        -q    Quiet mode (no notifications)

    Actions:
        i     Increase volume
        d     Decrease volume
        m     Toggle mute

    Examples:
        $(basename "$0") -o i 5
        $(basename "$0") -i m
        $(basename "$0") -p spotify d 10
EOF
    exit 1
}

# --- Send volume notification (text only) ---
notify_vol() {
    local vol=$1
    local dev_name=$2
    local bar
    bar=$(seq -s "." $((vol / 15)) | sed 's/[0-9]//g')
    # Debug: print what we're about to send
    echo "DEBUG notify_vol: vol='$vol' dev_name='$dev_name' isNotify='$isNotify'" >&2
    [[ "$isNotify" =~ ^(true|1)$ ]] && notify-send -a "Volume" -r 8 -t 2000 "$vol$bar" "$dev_name" 2>/dev/null
}

# --- Send mute notification (text only) ---
notify_mute() {
    local dev_name=$1
    local is_muted
    # Check mute status via wpctl
    if [[ "$current_device" == "playerctl" ]]; then
        # Playerctl "mute" is simulated by setting volume to 0
        is_muted=$(playerctl --player="$target" volume | awk '{print ($1 == "0.00" ? "yes" : "no")}')
    else
        # Check mute via wpctl (returns non-zero exit code if muted, or check volume output)
        is_muted=$(wpctl get-volume "$target" 2>/dev/null | grep -qi "muted" && echo "yes" || echo "no")
    fi

    if [[ "$isNotify" =~ ^(true|1)$ ]]; then
        if [[ "$is_muted" == "yes" ]]; then
            notify-send -a "Volume" -r 8 -t 2000 "🔇 muted" "$dev_name" 2>/dev/null
        else
            notify-send -a "Volume" -r 8 -t 2000 "🔊 unmuted" "$dev_name" 2>/dev/null
        fi
    fi
}

# --- Get human-readable name of default sink/source ---
get_device_name() {
    local wp_target="$1"
    wpctl inspect "$wp_target" 2>/dev/null | grep -oP 'node.description = "\K[^"]+' | head -1 || echo "Audio Device"
}

# --- Change volume (wpctl or playerctl) ---
change_volume() {
    local action=$1
    local step=$2
    local delta="-"
    [[ "$action" == "i" ]] && delta="+"

    case "$current_device" in
        pamixer) # We use 'pamixer' label to mean wpctl sink/source for legacy compatibility in parsing
            local limit=""
            if [[ $isVolumeBoost == true ]]; then
                limit=$(awk -v l="$boostLimit" 'BEGIN {print l/100}')
            else
                limit="1.0"
            fi
            wpctl set-volume -l "$limit" "$target" "${step}%${delta}"
            # Extract volume percentage robustly
            vol=$(wpctl get-volume "$target" 2>/dev/null | grep -oP '\d+\.\d+' | head -1 | awk '{printf "%.0f", $1 * 100}')
            [[ -z "$vol" ]] && vol=0
            ;;
        playerctl)
            playerctl --player="$target" volume "$(awk -v s="$step" 'BEGIN {printf "%.2f", s/100}')$delta"
            vol=$(playerctl --player="$target" volume | awk '{printf "%.0f", $0 * 100}')
            ;;
    esac
    notify_vol "$vol" "$dev_name"
}

# --- Toggle mute ---
toggle_mute() {
    case "$current_device" in
        pamixer)
            if [[ $current_device == "playerctl" ]]; then
                # playerctl doesn't have native mute, simulate with volume 0/save
                local cur_vol
                cur_vol=$(playerctl --player="$target" volume | awk '{printf "%.2f", $1}')
                local vol_file="/tmp/volumecontrol_last_${target:-all}"
                if [[ "$cur_vol" != "0.00" ]]; then
                    echo "$cur_vol" > "$vol_file"
                    playerctl --player="$target" volume 0
                elif [[ -f "$vol_file" ]]; then
                    playerctl --player="$target" volume "$(cat "$vol_file")"
                else
                    playerctl --player="$target" volume 0.5
                fi
            else
                wpctl set-mute "$target" toggle
            fi
            ;;
    esac
    notify_mute "$dev_name"
}

# --- List available audio sinks ---
list_sinks() {
    pw-dump | jq -r '.[] | select(.info?.props?."media.class" == "Audio/Sink") | .info?.props?."node.description"' | sort
}

# --- Select output device interactively ---
select_output() {
    local selection="$1"
    if [[ -n "$selection" ]]; then
        local device_id
        device_id=$(pw-dump | sel="$selection" jq -r '.[] | select(.info?.props?."media.class" == "Audio/Sink" and .info?.props?."node.description" == env.sel) | .info.props."object.id"')
        if wpctl set-default "$device_id" >/dev/null 2>&1; then
            notify-send -t 2000 -r 8 "Activated: $selection" 2>/dev/null
        else
            notify-send -t 2000 -r 8 -u critical "Error activating $selection" 2>/dev/null
        fi
    else
        # Try rofi, fallback to wofi, fallback to plain list
        if command -v rofi >/dev/null 2>&1; then
            selected=$(list_sinks | rofi -dmenu -p "Output Device")
        elif command -v wofi >/dev/null 2>&1; then
            selected=$(list_sinks | wofi --dmenu --prompt "Output Device")
        else
            list_sinks
            return
        fi
        [[ -n "$selected" ]] && select_output "$selected"
    fi
}

# --- Cycle to next output device ---
toggle_output() {
    local default_name
    default_name=$(get_device_name "$SINK")
    mapfile -t sinks < <(list_sinks)
    local count=${#sinks[@]}
    [[ $count -le 1 ]] && return

    local current_idx=0
    for i in "${!sinks[@]}"; do
        if [[ "${sinks[$i]}" == "$default_name" ]]; then
            current_idx=$i
            break
        fi
    done
    local next_idx=$(( (current_idx + 1) % count ))
    select_output "${sinks[$next_idx]}"
}

# --- Argument Parsing ---
while getopts "iop:stq" opt; do
    case $opt in
        i)
            current_device="pamixer"
            target="$SOURCE"
            dev_name=$(get_device_name "$target")
            ;;
        o)
            current_device="pamixer"
            target="$SINK"
            dev_name=$(get_device_name "$target")
            ;;
        p)
            current_device="playerctl"
            target="$OPTARG"
            dev_name=$(playerctl --list-all | grep -wi "$target" | head -1 || echo "$target")
            ;;
        s)
            select_output
            exit
            ;;
        t)
            toggle_output
            exit
            ;;
        q)
            isNotify=false
            ;;
        *) print_usage ;;
    esac
done
shift $((OPTIND - 1))

# Require a device to be selected first
[[ -z "$current_device" ]] && print_usage

# --- Execute Action ---
case $1 in
    i | d)
        change_volume "$1" "${2:-$step}"
        ;;
    m)
        toggle_mute
        ;;
    *)
        print_usage
        ;;
esac
