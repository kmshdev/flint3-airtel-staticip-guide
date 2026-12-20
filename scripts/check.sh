#!/bin/sh
# Read-only, local checks. Keep raw router data out of stdout and stderr.
set +x
exec 2>/dev/null
case "${1-}" in before|after) ;; *) echo 'usage: sh check.sh before|after'; exit 2 ;; esac
stop() { echo "STOP $1"; exit 1; }
get() { uci -q get "$1"; }
for tool in uci ip grep awk fw4 nft ifstatus jsonfilter; do
    command -v "$tool" >/dev/null || stop "missing $tool"
done
for package in network firewall dhcp; do
    changes=$( { uci changes "$package" || echo error; } | awk 'NR==1 {print "pending"}' )
    [ -z "$changes" ] || stop 'pending edits'
done
# Compare configured and live devices. Never rename a port or clone a MAC.
dev=$(get network.wan.device) || stop 'WAN device unknown'
[ "$dev" = eth0 ] && [ "$(get network.wan.proto)" = pppoe ] &&
    [ "$(get network.modem.device)" = "$dev" ] &&
    [ "$(get network.wan6.device)" = @wan ] &&
    [ "$(get network.wan6.proto)" = dhcpv6 ] || stop 'unsupported handoff'
link=$(ip link show dev "$dev") || stop 'WAN port absent'
# A legacy per-interface MAC override is optional. Compare locally if present.
expected=$(get network.wan.macaddr || :)
if [ -n "$expected" ]; then
    printf '%s\n' "$link" | awk -v wanted="$expected" '
        $1 == "link/ether" && tolower($2)==tolower(wanted) {ok=1}
        END {exit !ok}' || stop 'WAN MAC override mismatch'
fi
ppp=$(ip -4 -o addr show dev pppoe-wan) || stop 'PPP unavailable'
ppp=$(printf '%s\n' "$ppp" | awk 'NR==1 {split($4,a,"/");print a[1]}')
[ -n "$ppp" ] || stop 'no PPP IPv4'
rules=$(ip -4 rule show) && routes=$(ip -4 route show table all) &&
    main=$(ip -4 route show default) || stop 'cannot inspect routes'
fw4 check >/dev/null || stop 'firewall validation failed'
if [ "$1" = before ]; then
    for key in network.airtel4 network.airtel_default network.wan.ip4table firewall.airtel_snat; do
        if get "$key" >/dev/null; then stop 'existing configuration overlaps'; fi
    done
    if printf '%s\n' "$rules" "$routes" | grep -qw 13750; then stop 'table conflict'; fi
    printf '%s\n' "$main" | grep -qw pppoe-wan || stop 'unexpected default'
    echo 'PASS baseline subset. Verify provider details, zone and backup manually.'
    exit 0
fi
# route get asks the local kernel only. No probes leave the router.
paid=$(get network.airtel4.ipaddr) || stop 'static address absent'
[ -n "$paid" ] && [ "$paid" != "$ppp" ] || stop 'ambiguous source'
[ "$(get network.wan.ip4table)" = 13750 ] || stop 'PPP table'
route=$(ip -4 route get 1.1.1.1) || stop 'no primary route'
case " $route " in *" dev $dev "*) ;; *) stop 'primary device' ;; esac
case " $route " in *" src $paid "*) ;; *) stop 'primary source' ;; esac
route=$(ip -4 route get 1.1.1.1 from "$ppp") || stop 'no PPP route'
case " $route " in *" dev pppoe-wan table 13750 "*) ;; *) stop 'PPP policy' ;; esac
nft list chain inet fw4 srcnat_wan | grep -F AirtelStatic | grep -F "snat ip to $paid " >/dev/null ||
    stop 'inspect live SNAT'
echo 'PASS IPv4 route selection and named SNAT. Inspect rule order manually.'
[ "$(get glipv6.globals.enabled)" = 1 ] || stop 'GL IPv6 disabled'
state=$(ifstatus wan6) || stop 'wan6 unavailable'
field() { printf '%s\n' "$state" | jsonfilter -e "$1"; }
[ "$(field '@.up')" = true ] && [ "$(field '@.l3_device')" = pppoe-wan ] || stop 'wan6 down or wrong device'
[ -n "$(field '@["ipv6-prefix"][*].assigned.lan.address')" ] || stop 'no LAN delegation'
ip -6 addr show dev br-lan | grep -Eq 'inet6 [23].* scope global' || stop 'LAN global IPv6 missing'
ip -6 route show default | grep -qw pppoe-wan || stop 'IPv6 default missing'
echo 'PASS PPP IPv6 and LAN delegation. Check client egress and DNS separately.'
