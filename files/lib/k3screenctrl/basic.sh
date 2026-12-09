#!/bin/sh
. /etc/openwrt_release
PRODUCT_NAME=$(jsonfilter -e "@.model.name" < /etc/board.json 2>/dev/null)
PRODUCT_NAME=${PRODUCT_NAME:-K3}
HW_VERSION="A1"
FW_VERSION=${DISTRIB_REVISION:-25.12}
FW_VERSION=${FW_VERSION:0:17}
SW_VERSION=${DISTRIB_DESCRIPTION:-Kwrt}
SW_VERSION=${SW_VERSION:0:23}
MAC_ADDR=$(cat /sys/class/net/br-lan/address 2>/dev/null | tr "a-z" "A-Z")
[ -z "$MAC_ADDR" ] && MAC_ADDR=$(cat /sys/class/net/eth0/address 2>/dev/null | tr "a-z" "A-Z")
echo "$PRODUCT_NAME"
echo "$HW_VERSION"
echo "$FW_VERSION"
echo "$SW_VERSION"
echo "$MAC_ADDR"
