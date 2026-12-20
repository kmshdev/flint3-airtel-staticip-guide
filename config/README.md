# Airtel configuration examples

These are partial UCI sections for an existing Flint 3. Merge the fields in LuCI or your local configuration editor. Keep existing sections, credentials, DNS settings, LAN ports and device definitions. Avoid duplicate sections.

Replace **192.0.2.50** with the paid IPv4 address, **192.0.2.1** with its gateway and **192.168.1.0/24** with the ONT management subnet. The first two addresses are reserved for documentation. Use the physical device verified in [preparation](../docs/prepare.md).

The blocks describe the final state. Stage the new interface with `auto 0` until the firewall is live. Follow the activation order in the [panel](../docs/panel.md) or [shell](../docs/shell.md) walkthrough. Interface names are logical UCI sections. The physical device is shared. These examples assume the existing WAN zone already protects `eth0` via `modem`.

## 1. Set up the WAN firewall first

In **Network → Firewall**, edit the existing WAN zone. Keep `wan`, `wan6`, `modem` and other existing members. Include `airtel4` when creating that interface. Verify input DROP, output ACCEPT, forward REJECT, IPv4 masquerading and MSS clamping. Preserve LAN-to-WAN forwarding and the existing DHCPv6 and ICMPv6 rules. Check existing port forwards and UPnP mappings before bringing up a public address.

Add this NAT rule to the firewall configuration. The device match keeps PPPoE separate. The destination exclusion preserves access to the ONT. Explicit source translation matters because `eth0` also holds a private management address.

```uci
# /etc/config/firewall — restrict translation to plain Ethernet.
config nat 'airtel_snat'
    option name 'AirtelStatic'
    option family 'ipv4'
    option src 'wan'
    option device 'eth0'
    option proto 'all'
    option dest_ip '!192.168.1.0/24'
    option target 'SNAT'
    option snat_ip '192.0.2.50'
```

Run `fw4 check` and inspect `fw4 print` before activating the static address. Confirm the rule matches only output on `eth0`, excludes the ONT subnet and precedes generic masquerading in the WAN source NAT chain. Stop if the firmware drops any match.

## 2. Add static IPv4 and its default route

Add these sections to the network configuration. The tested /32 uses an explicit on-link gateway. Keep the existing private `modem` interface without a default route.

```uci
# /etc/config/network — keep the existing modem address on this port.
config interface 'airtel4'
    option proto 'static'
    option device 'eth0'
    option ipaddr '192.0.2.50'
    option netmask '255.255.255.255'
    option force_link '0'
    option metric '5'

# A /32 has no connected gateway subnet. Use the ISP-confirmed next hop.
config route 'airtel_default'
    option interface 'airtel4'
    option target '0.0.0.0/0'
    option gateway '192.0.2.1'
    option onlink '1'
    option source '192.0.2.50'
    option metric '5'
```

## 3. Retain PPPoE and request IPv6

Merge these fields into the existing network interfaces. Keep the current username and password. Remove any experimental forced IPCP address or `noip` override. Table 13750 isolates the PPP IPv4 default and lets netifd track its changing source address. Verify the resulting source rule after reconnecting.

```uci
# /etc/config/network — edit in place. Retain the existing PPP login.
config interface 'wan'
    option proto 'pppoe'
    option device 'eth0'
    option ipv6 '1'
    option ip4table '13750'

# Follow the logical PPP session across reconnects.
config interface 'wan6'
    option proto 'dhcpv6'
    option device '@wan'
    option disabled '0'
    option auto '1'
    option reqaddress 'try'
    option reqprefix 'auto'
    option delegate '1'
    option defaultroute '1'
```

## 4. Advertise a delegated prefix on the main LAN

In the existing network `lan` section set `ip6assign` to `64`. If there is an IPv6 prefix class filter, include `wan6`. A single delegated /64 can serve one ordinary SLAAC network. Keep guest and IoT allocations separate.

Merge the following into the existing DHCP section for LAN. Keep DHCPv4 leases, DNS options and reservations.

```uci
# /etc/config/dhcp — keep the existing DHCPv4 pool.
config dhcp 'lan'
    option ra 'server'
    option ra_slaac '1'
    option dhcpv6 'server'
    option ra_default '0'
```

Use LuCI's timed Save & Apply where available. Direct file edits require a separate backup and reload and do not inherit LuCI rollback.

## 5. Enable IPv6 in the GL.iNet admin panel

Open **Network → IPv6**, enable IPv6, select **Native**, leave the interface DNS on **Automatic** and click **Apply**. Allow about a minute for PPPoE and prefix delegation, then [verify both IP versions](../docs/verify.md).

The separate [global DNS setting](../docs/dns.md) controls custom upstream resolution.

On the test router the global switch was off even though OpenWrt had a DHCPv6 client configured. The client logged `Network unreachable` while trying to send solicitations. Enabling IPv6 in the GL.iNet panel resolved this.
