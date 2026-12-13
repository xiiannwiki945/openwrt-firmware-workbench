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

# Default to Simplified Chinese + Argon theme on first boot.
# Argon v3 has no own uci-defaults for theme selection, so set it here.
mkdir -p package/base-files/files/etc/uci-defaults
cat > package/base-files/files/etc/uci-defaults/99-luci-defaults <<'EOF'
#!/bin/sh
uci -q batch <<-EOU >/dev/null
	set luci.main.lang='zh_cn'
	set luci.main.mediaurlbase='/luci-static/argon'
	commit luci
EOU
exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/99-luci-defaults

# Keep root on /bin/ash. Do not enable zsh on this 16MB Flash / 128MB RAM device.
