#!/usr/bin/env bash
# =====================================================================
# 03-hyprland-caelestia.sh
# Jalankan sebagai USER BIASA (bukan root) setelah reboot & login TTY,
# pastikan sudah connect internet (nmtui / nmcli).
# =====================================================================
set -euo pipefail

if [ "$EUID" -eq 0 ]; then
    echo "!! Jangan jalankan sebagai root. Login sebagai user biasa lalu jalankan lagi."
    exit 1
fi

echo ">>> Update sistem..."
sudo pacman -Syu --noconfirm

echo ">>> Pastikan repo [multilib] aktif (dibutuhkan untuk lib32-*)..."
if ! grep -q "^\[multilib\]" /etc/pacman.conf; then
    sudo sed -i '/^#\[multilib\]/,/^#Include = \/etc\/pacman.d\/mirrorlist/ s/^#//' /etc/pacman.conf
    sudo pacman -Sy
fi

echo ">>> Install driver GPU..."
echo "    - iGPU Ryzen 3400G (Vega) -> amdgpu / mesa (open source, sudah bagus untuk Wayland)"
echo "    - GT 640 (Kepler, kartu tua) -> nouveau (open source, lebih stabil di Wayland"
echo "      dibanding driver proprietary NVIDIA legacy yang sudah tidak disupport resmi)"
sudo pacman -S --needed --noconfirm \
    mesa lib32-mesa vulkan-radeon lib32-vulkan-radeon \
    xf86-video-amdgpu \
    xf86-video-nouveau libva-mesa-driver \
    vulkan-icd-loader

echo ">>> Install paket dasar Wayland/Hyprland + audio (pipewire) + portal..."
sudo pacman -S --needed --noconfirm \
    hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
    kitty fish \
    pipewire pipewire-alsa pipewire-pulse pipewire-jack wireplumber \
    polkit-kde-agent \
    qt5-wayland qt6-wayland \
    grim slurp wl-clipboard cliphist hyprpicker \
    ttf-jetbrains-mono-nerd noto-fonts noto-fonts-emoji \
    network-manager-applet brightnessctl \
    sddm

echo ">>> Enable SDDM (login manager) & Bluetooth (opsional, aman diabaikan bila tidak ada BT)..."
sudo systemctl enable sddm

echo ">>> Install yay (AUR helper) kalau belum ada..."
if ! command -v yay &> /dev/null; then
    tmpdir=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$tmpdir/yay"
    (cd "$tmpdir/yay" && makepkg -si --noconfirm)
    rm -rf "$tmpdir"
fi

echo ">>> Install Caelestia CLI dari AUR..."
yay -S --needed --noconfirm caelestia-cli

echo ""
echo "=========================================================="
echo " Semua paket dasar sudah terpasang."
echo ""
echo " LANGKAH SELANJUTNYA (interaktif, jalankan manual):"
echo ""
echo "   caelestia install"
echo ""
echo " Perintah ini akan clone dotfiles caelestia-dots/caelestia ke"
echo " ~/.local/share/caelestia dan memasang konfigurasi Hyprland +"
echo " Quickshell secara otomatis (akan minta konfirmasi beberapa kali)."
echo "=========================================================="
echo ""
echo ">>> Membuat contoh konfigurasi monitor (edit setelah cek 'hyprctl monitors')..."
mkdir -p ~/.config/hypr
cat > ~/.config/hypr/monitors-example.conf <<'EOF'
# Contoh konfigurasi 2 monitor kamu.
# Setelah masuk Hyprland, jalankan `hyprctl monitors` di terminal untuk
# mendapatkan NAMA OUTPUT ASLI (misal DP-1, HDMI-A-1, DVI-I-1, dll),
# lalu ganti nama placeholder di bawah ini dan copy ke
# ~/.config/hypr/hypr-user.conf (caelestia) atau hyprland.conf.

# Monitor 1: terhubung ke iGPU AMD (Vega), 1600x900 @60Hz
monitor=DP-1,1600x900@60,0x0,1

# Monitor 2: terhubung ke GT 640 (nouveau), 1366x768 @59Hz, diletakkan di kanan monitor 1
monitor=DVI-I-1,1366x768@59,1600x0,1
EOF

echo ">>> Selesai. Setelah 'caelestia install', reboot dan pilih Hyprland di SDDM."
echo ">>> Cek nama output monitor dengan: hyprctl monitors"
