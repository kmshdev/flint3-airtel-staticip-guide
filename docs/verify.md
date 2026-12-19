# Verify and recover

## Check both IPv4 paths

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

Expect the paid IPv4 and a public IPv6 address from the delegated prefix. A link-local IPv6 address alone does not confirm delegation. If the router succeeds but LAN IPv4 fails, check LAN forwarding and the explicit SNAT counter. Confirm ONT management remains reachable. Repeat after a planned reconnect and reboot to check persistence.

## Recovery

If LuCI connectivity drops during a timed apply, let the rollback timer expire. If the configuration was already saved, use the same router and firmware to restore the private archive under **System → Backup / Flash Firmware**. Reconnect to the original LAN address and repeat the baseline checks. Avoid a factory reset.
