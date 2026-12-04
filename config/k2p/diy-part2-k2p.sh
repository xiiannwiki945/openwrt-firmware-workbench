#!/bin/bash
set -e

# K2P LAN address. Change this before building if it conflicts with another router.
sed -i 's/192.168.1.1/192.168.2.1/g' package/base-files/files/bin/config_generate

# Add a local build date without requiring rdate or an external time service.
BUILD_DATE="$(date +'%Y-%m-%d')"
if [ -f package/base-files/files/etc/openwrt_release ]; then
  sed -i "s/%C/%C (${BUILD_DATE})/g" package/base-files/files/etc/openwrt_release
fi

# Set a recognizable hostname.
sed -i 's/ImmortalWrt/K2P/g' package/base-files/files/bin/config_generate

# Keep root on /bin/ash. Do not enable zsh on this 16MB Flash / 128MB RAM device.
