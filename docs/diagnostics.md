# Local diagnostics

From the extracted repository on a LAN computer, after [verifying SSH access](prepare.md), review [check.sh](../scripts/check.sh). Substitute your router's LAN address. Choose the phase matching your setup.

```sh
ssh root@192.168.8.1 'sh -s -- before' < scripts/check.sh
```

After configuration and reconnection use

```sh
ssh root@192.168.8.1 'sh -s -- after' < scripts/check.sh
```

The commands send only script text. The script reads local UCI, iproute2, firewall and interface status without contacting a test host. It prints fixed diagnostics. Exit 0 means the checked subset passed, 1 means stop and investigate, 2 means incorrect arguments. SSH errors are separate. The detector assumes the documented untagged layout and exact interface names. It will stop on some legitimate alternatives.

- **Before** checks pending changes, PPP and modem settings, the existing PPP address, table collisions and firewall syntax. A configured WAN interface MAC override is compared locally when present. No port gets renamed. A match cannot identify a subscriber's allocation. Obtain the paid address and gateway from the provider.
- **After** checks kernel route selection, the named SNAT rule, global IPv6 switch, WAN6 device, LAN delegation, global address and IPv6 default. Output formats can differ across firmware. Compare failures with [manual checks](verify.md). A pass cannot validate every firewall match, credentials, actual reachability or DNS policy.

## Optional event breadcrumbs

Review [95-airtel](../scripts/95-airtel) first. It only logs allowlisted interface events, with one reason per update (prefix, route, then address in priority order). No probes, exported environment, network restarts or route changes. Run from the same computer. Exclusive creation protects any existing hook. The file is sourced by OpenWrt. If transfer fails, inspect the destination before retrying.

```sh
ssh root@192.168.8.1 'set -C; umask 022; cat > /etc/hotplug.d/iface/95-airtel' < scripts/95-airtel
```

On the router, simulate dispatch without bouncing the WAN. The first log entry is synthetic.

```sh
( ACTION=ifup; INTERFACE=wan6; . /etc/hotplug.d/iface/95-airtel )
logread -e airtel-watch
```

| Event | Next check after the connection settles |
| --- | --- |
| wan ifdown or ifup-failed | Check ONT link and PPP session locally. Check static egress independently. |
| wan ifup or address-change | Repeat the source-bound PPP test with the current address. |
| airtel4 route-change or ifup | Check the main default and SNAT order. |
| wan6 prefix-change or ifup | Compare the current delegation with the LAN and client prefix. |

Missing events alone do not establish a fault. Uninstall only your own unchanged copy after comparing it with the repository. Run `rm /etc/hotplug.d/iface/95-airtel` on the router. No restart is needed.

## Offline regression test

From the repository root on a POSIX host run `sh tests/run.sh`. The [suite](../tests/run.sh) uses shell doubles, including a simulated jsonfilter. It tests decisions and redaction, not real netifd, fw4, jsonfilter parsing or event delivery. No build or package installation is required.

OpenWrt references cover [interface identity](https://openwrt.org/docs/guide-user/base-system/persistent-ethernet-interface-naming-by-mac-address), [UCI routing options](https://openwrt.org/docs/guide-user/network/ucicheatsheet) and [iface events](https://openwrt.org/docs/guide-user/base-system/hotplug).
