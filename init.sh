#!/bin/sh
# Minimal initramfs script to boot standalone Debian rootfs from /data/linux.img on SM-P610 (gta4xlwifi)

export PATH=/bin:/sbin:/usr/bin:/usr/sbin

# Mount essential virtual filesystems
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev

# Give kernel a moment to settle block devices
sleep 2

# Create mount points
mkdir -p /mnt/data
mkdir -p /mnt/linux

# Mount userdata partition (/dev/block/by-name/userdata or /dev/sda32 on Exynos 9611)
if [ -e /dev/block/by-name/userdata ]; then
    mount -t ext4 -o rw,noatime /dev/block/by-name/userdata /mnt/data || mount -t f2fs -o rw,noatime /dev/block/by-name/userdata /mnt/data
elif [ -e /dev/sda32 ]; then
    mount -t ext4 -o rw,noatime /dev/sda32 /mnt/data || mount -t f2fs -o rw,noatime /dev/sda32 /mnt/data
else
    echo "ERROR: Could not find userdata partition!"
    exec /bin/sh
fi

# Check if linux.img exists
if [ ! -f /mnt/data/linux.img ]; then
    echo "ERROR: /mnt/data/linux.img not found! Dropping to emergency shell..."
    exec /bin/sh
fi

# Loop-mount the Debian rootfs image
losetup /dev/loop0 /mnt/data/linux.img
mount -t ext4 -o rw,noatime /dev/loop0 /mnt/linux

if [ $? -ne 0 ]; then
    echo "ERROR: Failed to mount /data/linux.img! Dropping to emergency shell..."
    exec /bin/sh
fi

# Move virtual mounts into the new root
mount --move /proc /mnt/linux/proc
mount --move /sys /mnt/linux/sys
mount --move /dev /mnt/linux/dev

# Optional: bind /mnt/data inside Linux so you can access Android storage if needed
mkdir -p /mnt/linux/mnt/android_data
mount --bind /mnt/data /mnt/linux/mnt/android_data

# Switch root to Debian systemd/init
exec switch_root /mnt/linux /sbin/init
