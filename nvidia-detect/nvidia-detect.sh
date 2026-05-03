#!/usr/bin/env bash

scrDir="$(dirname "$(realpath "$0")")"

detect_gpu() {
    lspci -k | grep -E "(VGA|3D)" | awk -F ': ' '{print $NF}'
}

detect_nvidia_gpu_name() {
    local gpu_info
    gpu_info=$(detect_gpu)

    if ! grep -iq nvidia <<<"$gpu_info"; then
        echo "No NVIDIA GPU detected"
        return 1
    fi

    local gpu_name
    while read -r -d ' ' nvcode; do
        gpu_name=$(awk -F '|' -v nvc="$nvcode" 'substr(nvc,1,length($3)) == $3 {print $4; exit}' "${scrDir}"/nvidia-db/nvidia*dkms)
        if [ -n "$gpu_name" ]; then
            echo "$gpu_name"
            return 0
        fi
    done <<<"$gpu_info"

    echo "NVIDIA GPU detected, but no match in database"
    return 1
}

case "${1}" in
    --name)
        detect_nvidia_gpu_name
        ;;
    *)
        detect_gpu
        ;;
esac
