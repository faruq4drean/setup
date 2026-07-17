#!/usr/bin/env bash
# =====================================================================
# dev-backend.sh
# Setup lingkungan development Backend di Arch Linux.
# Stack: Node.js, Python, Go, PHP + PostgreSQL, MySQL/MariaDB,
#        MongoDB, Redis + Docker.
# Jalankan sebagai USER BIASA (bukan root, tapi butuh sudo).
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

# ---------------------------------------------------------------------
# Node.js (kalau belum ada dari dev-frontend.sh)
# ---------------------------------------------------------------------
echo ">>> Cek Node.js (fnm)..."
if ! command -v fnm &> /dev/null; then
    curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell
    export PATH="$HOME/.local/share/fnm:$PATH"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [ -f "$rc" ] && ! grep -q "fnm env" "$rc" && {
            echo 'export PATH="$HOME/.local/share/fnm:$PATH"' >> "$rc"
            echo 'eval "$(fnm env --use-on-cd)"' >> "$rc"
        }
    done
fi
export PATH="$HOME/.local/share/fnm:$PATH"
eval "$(fnm env --use-on-cd)" 2>/dev/null || true
fnm install --lts 2>/dev/null || true
fnm default lts-latest 2>/dev/null || true

# ---------------------------------------------------------------------
# Python
# ---------------------------------------------------------------------
echo ">>> Install Python + tools..."
sudo pacman -S --needed --noconfirm python python-pip python-virtualenv python-pipx
pipx ensurepath
pipx install poetry || true

# ---------------------------------------------------------------------
# Go
# ---------------------------------------------------------------------
echo ">>> Install Go..."
sudo pacman -S --needed --noconfirm go

GOENV='export PATH="$HOME/go/bin:$PATH"'
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [ -f "$rc" ] && ! grep -qF "$GOENV" "$rc"; then
        echo "$GOENV" >> "$rc"
    fi
done
export PATH="$HOME/go/bin:$PATH"

# ---------------------------------------------------------------------
# PHP
# ---------------------------------------------------------------------
echo ">>> Install PHP + Composer..."
sudo pacman -S --needed --noconfirm php php-fpm composer

# ---------------------------------------------------------------------
# Databases
# ---------------------------------------------------------------------
echo ">>> Install PostgreSQL..."
sudo pacman -S --needed --noconfirm postgresql
if [ ! -d /var/lib/postgres/data/base ]; then
    sudo -iu postgres initdb -D /var/lib/postgres/data
fi
sudo systemctl enable --now postgresql
sudo -iu postgres createuser -s "$USER" 2>/dev/null || true
sudo -iu postgres createdb "$USER" 2>/dev/null || true

echo ">>> Install MariaDB (MySQL-compatible)..."
sudo pacman -S --needed --noconfirm mariadb
if [ ! -d /var/lib/mysql/mysql ]; then
    sudo mariadb-install-db --user=mysql --basedir=/usr --datadir=/var/lib/mysql
fi
sudo systemctl enable --now mariadb
echo "    (Jalankan 'sudo mariadb-secure-installation' manual untuk set password root)"

echo ">>> Install Redis..."
sudo pacman -S --needed --noconfirm redis
sudo systemctl enable --now redis

echo ">>> Install MongoDB (AUR, karena sudah tidak ada di repo resmi)..."
yay -S --needed --noconfirm mongodb-bin mongodb-tools-bin
sudo systemctl enable --now mongodb || echo "    (cek nama service: systemctl status mongodb / mongod)"

# ---------------------------------------------------------------------
# Docker
# ---------------------------------------------------------------------
echo ">>> Install Docker + Docker Compose..."
sudo pacman -S --needed --noconfirm docker docker-compose docker-buildx
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"

echo ""
echo "=========================================================="
echo " Backend dev environment selesai."
echo ""
echo "   PostgreSQL : aktif, user '$USER' sudah bisa 'psql'"
echo "   MariaDB    : aktif, jalankan 'sudo mariadb-secure-installation'"
echo "   Redis      : aktif di port 6379"
echo "   MongoDB    : aktif (AUR mongodb-bin)"
echo "   Docker     : aktif — LOGOUT & LOGIN ULANG agar grup 'docker' aktif"
echo ""
echo " PENTING: reload shell (source ~/.bashrc) atau buka terminal baru"
echo " agar node/go/pipx terdeteksi di PATH."
echo "=========================================================="
