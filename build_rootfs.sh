#!/bin/bash
# Run this script in a Linux environment (or GitHub Actions) to generate an 8GB Debian ARM64 LXQt linux.img
set -e

IMG_NAME="linux.img"
IMG_SIZE_MB=8192

echo "Creating ${IMG_SIZE_MB}MB ext4 image..."
dd if=/dev/zero of=$IMG_NAME bs=1M count=$IMG_SIZE_MB status=progress
mkfs.ext4 -F $IMG_NAME

mkdir -p /mnt/debian_build
mount -o loop $IMG_NAME /mnt/debian_build

echo "Bootstrapping Debian Bookworm ARM64..."
qemu-debootstrap --arch=arm64 bookworm /mnt/debian_build http://deb.debian.org/debian || debootstrap --arch=arm64 bookworm /mnt/debian_build http://deb.debian.org/debian

# Configure basic system files inside chroot
cat << 'EOF' > /mnt/debian_build/etc/fstab
/dev/loop0 / ext4 defaults,noatime 0 1
EOF

echo "p610-linux" > /mnt/debian_build/etc/hostname

chroot /mnt/debian_build /bin/bash -c "
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
  lxqt-core openbox xinit xserver-xorg-video-fbdev xserver-xorg-input-libinput \
  network-manager wpasupplicant onboard chromium ublock-origin-lite \
  lightdm dbus-x11 sudo nano zram-tools firmware-linux-free

# Create default user 'tablet' with password 'tablet'
useradd -m -s /bin/bash -G sudo,video,audio,netdev tablet
echo 'tablet:tablet' | chpasswd
echo 'root:root' | chpasswd

# Enable ZRAM (2GB compressed swap)
echo 'PERCENT=50' > /etc/default/zramswap
echo 'ALGO=lz4' >> /etc/default/zramswap
"

umount /mnt/debian_build
echo "Done! Copy $IMG_NAME to /data/linux.img on your SM-P610."
