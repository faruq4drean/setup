#!/usr/bin/env bash
# =====================================================================
# 01-install.sh
# Jalankan dari Arch Linux LIVE ISO (root, sudah connect internet).
# Script ini akan MENGHAPUS SEMUA DATA di $DISK. Edit variabel dulu!
# =====================================================================
set -euo pipefail

### === EDIT VARIABEL INI DULU ==========================================
DISK="/dev/sda"          # cek dengan `lsblk`, contoh nvme: /dev/nvme0n1
HOSTNAME="archpc"
USERNAME="user"
TIMEZONE="Asia/Jakarta"
LOCALE="en_US.UTF-8"
KEYMAP="us"
SWAP_SIZE="8G"            # sesuaikan RAM (Ryzen 3400G biasanya 8-16GB)
### ======================================================================

echo ">>> Cek mode boot UEFI..."
if [ ! -d /sys/firmware/efi ]; then
    echo "!! Sistem tidak boot dalam mode UEFI. Script ini untuk UEFI saja. Batal."
    exit 1
fi

echo ">>> Sinkronisasi waktu..."
timedatectl set-ntp true

echo ">>> Set keymap console..."
loadkeys "$KEYMAP" || true

echo ">>> Partisi disk $DISK (GPT: EFI 512M, swap ${SWAP_SIZE}, root sisanya)..."
sgdisk --zap-all "$DISK"
sgdisk -n1:0:+512M -t1:ef00 -c1:EFI "$DISK"
sgdisk -n2:0:+${SWAP_SIZE} -t2:8200 -c2:SWAP "$DISK"
sgdisk -n3:0:0 -t3:8300 -c3:ROOT "$DISK"

# deteksi nama partisi (nvme pakai p1/p2/p3, sata/scsi langsung 1/2/3)
if [[ "$DISK" == *"nvme"* ]]; then
    EFI_PART="${DISK}p1"
    SWAP_PART="${DISK}p2"
    ROOT_PART="${DISK}p3"
else
    EFI_PART="${DISK}1"
    SWAP_PART="${DISK}2"
    ROOT_PART="${DISK}3"
fi

echo ">>> Format partisi..."
mkfs.fat -F32 "$EFI_PART"
mkswap "$SWAP_PART"
mkfs.ext4 -F "$ROOT_PART"

echo ">>> Mount partisi..."
mount "$ROOT_PART" /mnt
mkdir -p /mnt/boot
mount "$EFI_PART" /mnt/boot
swapon "$SWAP_PART"

echo ">>> Update mirrorlist (reflector)..."
pacman -Sy --noconfirm reflector
reflector --country Indonesia,Singapore --latest 10 --sort rate --save /etc/pacman.d/mirrorlist || true

echo ">>> Pacstrap base system..."
pacstrap -K /mnt \
    base base-devel linux linux-firmware linux-headers \
    networkmanager sudo vim nano git \
    grub efibootmgr \
    amd-ucode \
    reflector

echo ">>> Generate fstab..."
genfstab -U /mnt >> /mnt/etc/fstab

echo ">>> Menyalin script chroot & hyprland ke sistem baru..."
cp "$(dirname "$0")/02-chroot.sh" /mnt/root/02-chroot.sh
cp "$(dirname "$0")/03-hyprland-caelestia.sh" /mnt/root/03-hyprland-caelestia.sh
chmod +x /mnt/root/02-chroot.sh /mnt/root/03-hyprland-caelestia.sh

# simpan variabel supaya bisa dipakai script 2
cat > /mnt/root/install-vars.sh <<EOF
HOSTNAME="$HOSTNAME"
USERNAME="$USERNAME"
TIMEZONE="$TIMEZONE"
LOCALE="$LOCALE"
KEYMAP="$KEYMAP"
EOF

echo ""
echo "=========================================================="
echo " Base system selesai di-install."
echo " Lanjut dengan perintah:"
echo ""
echo "   arch-chroot /mnt /root/02-chroot.sh"
echo ""
echo "=========================================================="
