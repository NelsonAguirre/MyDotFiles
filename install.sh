#!/bin/bash
# Script de instalación para dotfiles - Configura temas después de stow
# Ejecutar una sola vez después de: stow -t ~ Config

set -e

echo "🔧 Preparando directorios y ejecutando stow..."
bash stow-prepare.sh

echo "📦 Instalando paru (AUR helper)..."
if ! command -v paru &>/dev/null; then
    git clone https://aur.archlinux.org/paru.git
    (cd paru && makepkg -si)
    rm -rf paru
else
    echo "    ℹ️  paru ya está instalado"
fi

echo "🌐 Configurando NetworkManager..."
sudo pacman -S --needed --noconfirm networkmanager
sudo systemctl enable NetworkManager

echo "🔊 Instalando y configurando audio (PipeWire)..."
sudo pacman -S --needed --noconfirm pipewire pipewire-pulse pipewire-alsa wireplumber
systemctl --user enable pipewire pipewire-pulse wireplumber

echo "🖥️ Instalando paquetes core de Hyprland..."
paru -S --needed --noconfirm hyprland waybar hyprlock wlogout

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
mkdir -p ~/.config/gtk-3.0
GTK3_INI=~/.config/gtk-3.0/settings.ini
if [ ! -f "$GTK3_INI" ]; then
    echo '[Settings]' > "$GTK3_INI"
    echo 'gtk-application-prefer-dark-theme=1' >> "$GTK3_INI"
else
    grep -q '^\[Settings\]' "$GTK3_INI" || echo '[Settings]' >> "$GTK3_INI"
    if grep -q '^gtk-application-prefer-dark-theme' "$GTK3_INI"; then
        sed -i 's/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=1/' "$GTK3_INI"
    else
        sed -i '/^\[Settings\]/a gtk-application-prefer-dark-theme=1' "$GTK3_INI"
    fi
fi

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

# Configurar aplicaciones por defecto para tipos de archivo
if command -v xdg-mime &>/dev/null; then
    echo "  → Configurando aplicaciones por defecto para tipos de archivo..."
    # PDFs con Zathura
    xdg-mime default org.pwmt.zathura.desktop application/pdf
    # Imágenes con sxiv
    xdg-mime default sxiv.desktop image/png image/jpeg image/gif image/webp image/bmp image/tiff image/svg+xml image/x-xpixmap
fi

echo "✅ Configuración completada. Reinicia Hyprland para aplicar cambios."
