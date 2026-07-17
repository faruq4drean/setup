#!/usr/bin/env bash
# =====================================================================
# dev-frontend.sh
# Setup lingkungan development Frontend di Arch Linux.
# Jalankan sebagai USER BIASA (bukan root).
# =====================================================================
set -euo pipefail

if [ "$EUID" -eq 0 ]; then
    echo "!! Jangan jalankan sebagai root."
    exit 1
fi

echo ">>> Update sistem..."
sudo pacman -Syu --noconfirm

echo ">>> Pastikan yay (AUR helper) tersedia..."
if ! command -v yay &> /dev/null; then
    tmpdir=$(mktemp -d)
    git clone https://aur.archlinux.org/yay.git "$tmpdir/yay"
    (cd "$tmpdir/yay" && makepkg -si --noconfirm)
    rm -rf "$tmpdir"
fi

echo ">>> Install tools dasar..."
sudo pacman -S --needed --noconfirm git base-devel unzip curl wget jq

echo ">>> Install fnm (Fast Node Manager)..."
if ! command -v fnm &> /dev/null; then
    curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell
fi

# tambahkan fnm ke shell config (bash & zsh) kalau belum ada
FNM_INIT='eval "$(fnm env --use-on-cd)"'
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ -f "$rc" ] && ! grep -qF "$FNM_INIT" "$rc"; then
        {
            echo ''
            echo '# fnm (Node Version Manager)'
            echo 'export PATH="$HOME/.local/share/fnm:$PATH"'
            echo "$FNM_INIT"
        } >> "$rc"
    fi
done

export PATH="$HOME/.local/share/fnm:$PATH"
eval "$(fnm env --use-on-cd)"

echo ">>> Install Node.js LTS via fnm..."
fnm install --lts
fnm use lts-latest
fnm default lts-latest

echo ">>> Enable corepack (pnpm & yarn)..."
corepack enable
corepack prepare pnpm@latest --activate
corepack prepare yarn@stable --activate

echo ">>> Install global npm packages umum..."
npm install -g typescript ts-node vite eslint prettier npm-check-updates serve

echo ">>> Install browser untuk testing (Chromium)..."
sudo pacman -S --needed --noconfirm chromium

echo ">>> Install VS Code (AUR, binary resmi Microsoft)..."
yay -S --needed --noconfirm visual-studio-code-bin

echo ""
echo "=========================================================="
echo " Frontend dev environment selesai."
echo "   node   : $(fnm exec -- node -v 2>/dev/null || echo 'restart terminal dulu')"
echo "   pnpm   : via 'corepack pnpm -v'"
echo "   yarn   : via 'corepack yarn -v'"
echo ""
echo " PENTING: reload shell dulu (source ~/.bashrc atau buka terminal baru)"
echo " agar 'fnm', 'node', 'pnpm', 'yarn' terdeteksi di PATH."
echo ""
echo " Contoh mulai project:"
echo "   npm create vite@latest my-app"
echo "   cd my-app && pnpm install && pnpm dev"
echo "=========================================================="
