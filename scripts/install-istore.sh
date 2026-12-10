#!/bin/sh
# Install the vendored iStore packages into an OpenWrt build tree.
# Usage: scripts/install-istore.sh /path/to/openwrt
set -eu

if [ "$#" -ne 1 ]; then
    echo "Usage: $0 /path/to/openwrt" >&2
    exit 2
fi

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SRC="$SCRIPT_DIR/../vendor/istore/luci"
BUILD_DIR=$(CDPATH= cd -- "$1" && pwd)

for pkg in luci-app-store luci-lib-taskd luci-lib-xterm taskd; do
    if [ ! -f "$SRC/$pkg/Makefile" ]; then
        echo "Missing vendored package: $pkg" >&2
        exit 1
    fi
done

# Normally diy.sh initializes feeds first. Keep a scoped fallback so this helper
# also works when called directly on a fresh OpenWrt tree.
if [ ! -f "$BUILD_DIR/feeds/luci/luci.mk" ]; then
    echo "LuCI feed is not initialized; updating and installing it"
    (
        cd "$BUILD_DIR"
        ./scripts/feeds update luci
        ./scripts/feeds install -a -p luci
    )
fi

mkdir -p "$BUILD_DIR/feeds/luci"
for pkg in luci-app-store luci-lib-taskd luci-lib-xterm taskd; do
    rm -rf "$BUILD_DIR/feeds/luci/$pkg"
    cp -R "$SRC/$pkg" "$BUILD_DIR/feeds/luci/$pkg"
    echo "Installed vendored package: $pkg"
done
