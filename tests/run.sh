#!/bin/sh
# Source each script in an isolated shell with command doubles. No router required.
set -eu
cd "$(dirname "$0")/.."
for file in scripts/* tests/*.sh; do sh -n "$file"; done
# Synthetic locally administered addresses. UCI and ip may use different case.
mac_prefix=02:00:00:00:00
uci() {
    case "$*" in
        'changes network') if [ "$scenario" = pending ]; then echo PRIVATE; fi ;;
        'changes firewall'|'changes dhcp') ;;
        '-q get network.wan.device'|'-q get network.modem.device') echo eth0 ;;
        '-q get network.wan.macaddr')
            case "$scenario" in
                match) echo "$mac_prefix:AB" ;;
                mismatch) echo "$mac_prefix:AC" ;;
                *) return 1 ;;
            esac ;;
        '-q get network.wan.proto') echo pppoe ;;
        '-q get network.wan6.device') echo @wan ;;
        '-q get network.wan6.proto') echo dhcpv6 ;;
        '-q get network.airtel4.ipaddr') echo 192.0.2.50 ;;
        '-q get network.wan.ip4table') [ "$phase" = after ] || return 1; echo 13750 ;;
        '-q get glipv6.globals.enabled') [ "$scenario" = disabled ] && echo 0 || echo 1 ;;
        *) return 1 ;;
    esac
}
ip() {
    case "$*" in
        'link show dev eth0')
            echo '4: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 state UP'
            echo "    link/ether $mac_prefix:ab" ;;
        '-4 -o addr show dev pppoe-wan') echo '1: pppoe-wan inet 198.51.100.8 peer PRIVATE' ;;
        '-4 rule show') if [ "$scenario" = conflict ]; then echo 'lookup 13750'; fi ;;
        '-4 route show table all') [ "$scenario" != error ] ;;
        '-4 route show default'|'-6 route show default') echo 'default dev pppoe-wan' ;;
        '-4 route get 1.1.1.1') echo '1.1.1.1 via 192.0.2.1 dev eth0 src 192.0.2.50 uid 0' ;;
        '-4 route get 1.1.1.1 from 198.51.100.8') [ "$scenario" != policy ] || return 1
            echo '1.1.1.1 dev pppoe-wan table 13750 uid 0' ;;
        '-6 addr show dev br-lan') echo 'inet6 2001:db8::1/64 scope global' ;;
        *) return 1 ;;
    esac
}
nft() { echo 'snat ip to 192.0.2.50 comment "!fw4: AirtelStatic"'; }
fw4() { echo PRIVATE >&2; }
ifstatus() { echo PRIVATE; }
jsonfilter() {
    read -r data
    case "$2" in
        '@.up') echo true ;;
        '@.l3_device') echo pppoe-wan ;;
        '@["ipv6-prefix"][*].assigned.lan.address') [ "$scenario" = nopd ] || echo '2001:db8::' ;;
    esac
}
check() {
    phase=$1 scenario=$2 expected=$3 status=0
    output=$(set +e; set -- "$phase"; . ./scripts/check.sh 2>&1) || status=$?
    [ "$status" = "$expected" ] || { echo "failed $phase $scenario"; exit 1; }
    case "$output" in *PRIVATE*|*"$mac_prefix"*|*192.0*|*198.51*|*2001:*|'') exit 1 ;; esac
    echo "PASS $phase $scenario"
}
check before ok 0
check before pending 1
check before conflict 1
check before error 1
check before match 0
check before mismatch 1
check after ok 0
check after disabled 1
check after policy 1
check after nopd 1
logger() { echo "$*"; }
event=untouched
hook() {
    INTERFACE=$1 ACTION=$2 IFUPDATE_PREFIXES=$3 IFUPDATE_ROUTES=0 IFUPDATE_ADDRESSES=0
    output=$(. ./scripts/95-airtel; echo "$event")
    [ "$output" = "$4" ] || exit 1
}
hook wan6 ifupdate 1 '-t airtel-watch wan6 prefix-change
untouched'
hook wan ifdown 0 '-t airtel-watch wan ifdown
untouched'
hook wan ifupdate 0 untouched
hook PRIVATE ifup 0 untouched
hook wan PRIVATE 0 untouched
echo 'PASS hotplug dispatch, redaction and parent shell'
