#!/bin/bash
# Script de instalación para dotfiles - Configura temas después de stow
# Ejecutar una sola vez después de: stow -t ~ Config

set -e

echo "📦 Instalando paru (AUR helper)..."
if ! command -v paru &>/dev/null; then
    git clone https://aur.archlinux.org/paru.git
    (cd paru && makepkg -si)
    rm -rf paru
else
    echo "    ℹ️  paru ya está instalado"
fi

echo "🌐 Configurando NetworkManager..."
sudo pacman -S --needed --noconfirm NetworkManager
sudo systemctl enable NetworkManager

echo "🔊 Instalando y configurando audio (PipeWire)..."
sudo pacman -S --needed --noconfirm pipewire pipewire-pulse pipewire-alsa wireplumber
systemctl --user enable pipewire pipewire-pulse wireplumber

echo "🖥️ Instalando paquetes core de Hyprland..."
paru -S --needed --noconfirm hyprland-git waybar-git hyprlock-git wlogout-git

echo "📦 Instalando paquetes desde packages.list..."
if [ -f packages.list ]; then
    grep -v '^#' packages.list | grep -v '^$' | xargs paru -S --needed --noconfirm
else
    echo "    ⚠️  packages.list no encontrado, omitiendo instalación de paquetes"
fi

echo "🎨 Configurando tema oscuro del sistema..."

# Copia de symlinks

stow -t ~ Config

# Configurar TPM (Tmux Plugin Manager)
echo "  → Configurando TPM (Tmux Plugin Manager)..."
mkdir -p ~/.tmux/plugins
if [ ! -d ~/.tmux/plugins/tpm ]; then
    git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
else
    echo "    ℹ️  TPM ya está instalado"
fi

# Instalar plugins de tmux con TPM
if [ -f ~/.tmux/plugins/tpm/bin/install_plugins ]; then
    echo "  → Instalando plugins de tmux..."
    ~/.tmux/plugins/tpm/bin/install_plugins
fi

# Aplicar configuración de tmux
echo "  → Configurando tmux..."
if tmux info &>/dev/null; then
    # Hay un servidor corriendo, aplicar directamente
    tmux source-file ~/.tmux.conf
else
    # Iniciar tmux, aplicar configuración y salir
    tmux new-session -d -s temp
    tmux source-file ~/.tmux.conf
    tmux kill-session -t temp
fi

# Configurar GTK a través de gsettings (se guarda permanentemente en dconf)
echo "  → Configurando GTK theme y color-scheme..."
gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita-dark'
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
gsettings set org.gnome.desktop.interface gtk-application-prefer-dark-theme true

# Configurar Qt6 si está instalado qt6ct
if command -v qt6ct &>/dev/null; then
    echo "  → Configurando Qt6 para tema oscuro..."
    mkdir -p ~/.config/qt6ct
    cat > ~/.config/qt6ct/qt6ct.conf << 'EOF'
[Appearance]
style=kvantum
color_scheme=Adwaita:dark
icon_theme=Papirus-Dark
EOF
fi

echo "✅ Configuración completada. Reinicia Hyprland para aplicar cambios."
