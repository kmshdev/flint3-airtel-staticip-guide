# Verify and recover

## Check both IPv4 paths

Keep results private. The HTTPS checks contact Cloudflare and show real addresses. Use a client with curl and a router with curl, iproute2 and nftables. If a tool is missing, stop before changing the WAN and check firmware compatibility.

On the router, inspect the default route, the rule for the current PPP address and the NAT rule order.

```sh
ip -4 route get 1.1.1.1
ip -4 rule show
ip -4 route show table 13750
nft list chain inet fw4 srcnat_wan
curl -4 --noproxy '*' -fsS --max-time 10 https://1.1.1.1/cdn-cgi/trace | grep '^ip='
```

The normal lookup should show the static gateway, `eth0` and the paid source address. The external result should match. Test the second path without hardcoding a dynamic address.

```sh
(
    ppp=$(ip -4 -o addr show dev pppoe-wan | awk '{split($4,a,"/"); print a[1]; exit}')
    [ -n "$ppp" ] || exit 1
    ip -4 route get 1.1.1.1 from "$ppp" | grep 'dev pppoe-wan' || exit 1
    curl -4 --interface "$ppp" --noproxy '*' -fsS --max-time 10 https://1.1.1.1/cdn-cgi/trace | grep '^ip='
)
```

The second result should match the current PPP address. If it fails, check table 13750 and its source rule. Choosing a LAN client for PPP requires an additional policy rule and is outside this baseline.

## Check IPv6 and a LAN client

On GL.iNet firmware, check the global switch and the kernel settings first.

```sh
uci -q get glipv6.globals.enabled
cat /proc/sys/net/ipv6/conf/pppoe-wan/disable_ipv6
cat /proc/sys/net/ipv6/conf/br-lan/disable_ipv6
/etc/init.d/odhcpd status
```

Expect `1`, `0`, `0` and `running`, in that order. If the global switch is off, [enable Native IPv6](../config/README.md#5-enable-ipv6-in-the-glinet-admin-panel).

On the router, look for a delegated prefix, an IPv6 default and a public address on the LAN bridge.

```sh
ifstatus wan6
ip -6 route show default
ip -6 addr show dev br-lan
```

On a main-LAN computer with VPN and proxy routing disabled, run both checks.

```sh
curl -4 --noproxy '*' -fsS --max-time 10 https://www.cloudflare.com/cdn-cgi/trace | grep '^ip='
curl -6 --noproxy '*' -fsS --max-time 10 https://www.cloudflare.com/cdn-cgi/trace | grep '^ip='
```

Expect the paid IPv4 and a public IPv6 address from the delegated prefix. A link-local IPv6 address alone does not confirm delegation. If the router succeeds but LAN IPv4 fails, check LAN forwarding and the explicit SNAT counter. Confirm ONT management remains reachable.

## Optional checks

Run the [redacted after check](diagnostics.md) and repeat the [DNS test](dns.md) if configured. A previous temporary ingress filter can block replies. Inspect `nft list tables` locally for stale test tables and review ownership before cleanup. Never flush the ruleset.

## Check persistence

Save a new private backup of the working configuration in LuCI and keep the original backup separately. When a short outage is acceptable, reboot the Flint 3 and allow about two minutes for reconnection. Repeat the router and client checks above. The paid IPv4 should stay the same. Compare the PPP IPv4 and LAN IPv6 against the current assignments because they can change.

## Recovery

If LuCI connectivity drops during a timed apply, let the rollback timer expire. If the configuration was already saved, use the same router and firmware to restore the private archive under **System → Backup / Flash Firmware**. Reconnect to the original LAN address and repeat the baseline checks. Avoid a factory reset.
