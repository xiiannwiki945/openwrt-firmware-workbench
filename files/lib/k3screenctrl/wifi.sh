#!/bin/sh
COMPLETE_STAT=`wifi status`
print_wifi_info() {
    local ucidev=$1
    local status device_json ssid psk client_count=0 enabled=0
    device_json=`echo $COMPLETE_STAT | jsonfilter -e "@.$ucidev"`
    if [ -n "$device_json" ]; then
        status=`echo $device_json | jsonfilter -e "@.disabled"`
        if [ "x$status" = "xfalse" ]; then
            ssid=`echo $device_json | jsonfilter -e "@.interfaces[0].config.ssid"`
            psk=`echo $device_json | jsonfilter -e "@.interfaces[0].config.key"`
            local ifname=$(iwinfo 2>/dev/null | awk -v s="$ssid" '/ESSID/{if(index($0,s)){print $1;exit}}')
            [ -z "$ifname" ] && ifname=$(iw dev 2>/dev/null | awk '/Interface/{print $2;exit}')
            client_count=`iwinfo "$ifname" assoclist 2>/dev/null | grep -c dBm`
            enabled=1
        fi
    fi
    echo "$ssid"
    local hide=$(uci get k3screenctrl.@general[0].psk_hide 2>/dev/null); hide=${hide:-1}
    if [ "$hide" -eq 1 ]; then echo "$psk" | sed 's/./*/g'; else echo "$psk"; fi
    echo "$enabled"
    echo "$client_count"
}
echo 0
print_wifi_info radio0
print_wifi_info radio1
print_wifi_info radiox
