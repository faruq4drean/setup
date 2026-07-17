#!/usr/bin/env bash
# =====================================================================
# 02-chroot.sh
# Dijalankan DI DALAM arch-chroot /mnt (otomatis dipanggil via:
#   arch-chroot /mnt /root/02-chroot.sh
# =====================================================================
set -euo pipefail

source /root/install-vars.sh

echo ">>> Set timezone: $TIMEZONE"
ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
hwclock --systohc

echo ">>> Set locale: $LOCALE"
sed -i "s/^#${LOCALE}/${LOCALE}/" /etc/locale.gen
locale-gen
echo "LANG=${LOCALE}" > /etc/locale.conf

echo ">>> Set keymap console: $KEYMAP"
echo "KEYMAP=${KEYMAP}" > /etc/vconsole.conf

echo ">>> Set hostname: $HOSTNAME"
echo "$HOSTNAME" > /etc/hostname
cat > /etc/hosts <<EOF
127.0.0.1   localhost
::1         localhost
127.0.1.1   ${HOSTNAME}.localdomain ${HOSTNAME}
EOF

echo ">>> Konfigurasi mkinitcpio (tambah amdgpu di MODULES agar KMS lebih awal)..."
sed -i 's/^MODULES=(.*)/MODULES=(amdgpu)/' /etc/mkinitcpio.conf
mkinitcpio -P

echo ">>> Set root password:"
passwd

echo ">>> Membuat user: $USERNAME"
useradd -m -G wheel,video,audio,input,storage -s /bin/bash "$USERNAME"
echo ">>> Set password untuk $USERNAME:"
passwd "$USERNAME"

echo ">>> Aktifkan grup wheel di sudoers..."
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers

echo ">>> Install & konfigurasi GRUB (UEFI)..."
grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg

echo ">>> Enable NetworkManager..."
systemctl enable NetworkManager

echo ">>> Pindahkan script hyprland ke home user $USERNAME..."
mv /root/03-hyprland-caelestia.sh "/home/${USERNAME}/03-hyprland-caelestia.sh"
chown "${USERNAME}:${USERNAME}" "/home/${USERNAME}/03-hyprland-caelestia.sh"
chmod +x "/home/${USERNAME}/03-hyprland-caelestia.sh"

echo ""
echo "=========================================================="
echo " Konfigurasi sistem selesai."
echo " Ketik 'exit', lalu:"
echo ""
echo "   umount -R /mnt"
echo "   reboot"
echo ""
echo " Setelah reboot & login sebagai '$USERNAME', jalankan:"
echo "   ./03-hyprland-caelestia.sh"
echo "=========================================================="
