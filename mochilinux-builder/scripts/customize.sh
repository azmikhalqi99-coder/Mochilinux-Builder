#!/bin/bash
set -e

echo "=== Starting Mochilinux Build Process ==="

BUILD_DIR="build"
WORK_DIR="${BUILD_DIR}/work"
OUTPUT_DIR="${BUILD_DIR}/output"

mkdir -p "${WORK_DIR}" "${OUTPUT_DIR}"

echo "Downloading base Ubuntu ISO..."
wget -q --show-progress https://releases.ubuntu.com/22.04/ubuntu-22.04.3-desktop-amd64.iso -O "${BUILD_DIR}/stock.iso"

echo "Extracting stock ISO..."
mkdir -p "${WORK_DIR}/iso_root"
sudo apt-get install -y libarchive-tools > /dev/null 2>&1
bsdtar -C "${WORK_DIR}/iso_root" -xf "${BUILD_DIR}/stock.iso"

echo "Extracting SquashFS file system..."
mkdir -p "${WORK_DIR}/squashfs_root"
sudo unsquashfs -d "${WORK_DIR}/squashfs_root" "${WORK_DIR}/iso_root/casper/filesystem.squashfs"

echo "Applying Mochilinux branding and configurations..."

if [ -f "logo.png" ]; then
    sudo cp logo.png "${WORK_DIR}/squashfs_root/usr/share/backgrounds/warty-final-ubuntu.png"
    echo "Custom logo applied as wallpaper!"
fi

echo 'echo "=========================================="' | sudo tee -a "${WORK_DIR}/squashfs_root/etc/bash.bashrc"
echo 'echo " Welcome to Mochilinux (Custom Build)  "' | sudo tee -a "${WORK_DIR}/squashfs_root/etc/bash.bashrc"
echo 'echo "=========================================="' | sudo tee -a "${WORK_DIR}/squashfs_root/etc/bash.bashrc"

echo "Repacking filesystem.squashfs..."
sudo rm "${WORK_DIR}/iso_root/casper/filesystem.squashfs"
sudo mksquashfs "${WORK_DIR}/squashfs_root" "${WORK_DIR}/iso_root/casper/filesystem.squashfs" -comp xz -Xbcj x86 -b 1M

printf $(sudo du -sx --block-size=1 "${WORK_DIR}/squashfs_root" | cut -f1) | sudo tee "${WORK_DIR}/iso_root/casper/filesystem.size" > /dev/null

echo "Generating bootable Mochilinux ISO..."
cd "${WORK_DIR}/iso_root"

sudo xorriso -as mkisofs \
  -r -V "Mochilinux" \
  -o "../../${OUTPUT_DIR}/Mochilinux-Desktop-x86_64.iso" \
  -J -l -b boot/grub/i386-pc/eltorito.img \
  -c boot.catalog \
  -no-emul-boot -boot-load-size 4 -boot-info-table \
  -eltorito-alt-boot \
  -e EFI/boot/bootx64.efi \
  -no-emul-boot -isohybrid-gpt-basdat \
  .

echo "=== Mochilinux Build Completed Successfully! ==="
