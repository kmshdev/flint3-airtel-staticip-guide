# Airtel FTTH on the GL.iNet Flint 3

This guide covers a GL-BE9300 running GL.iNet's OpenWrt 23.05 build behind a bridged TP-Link XZ000-G7. It assumes a working PPPoE login and an Airtel static IPv4 service delivered over Ethernet. Confirm your own provisioning before using the examples.

| Traffic | OpenWrt interface | Path |
| --- | --- | --- |
| Normal IPv4 internet access | `airtel4` | Static IPoE on `eth0` via the Airtel gateway |
| Selected IPv4 connections | `wan` | PPPoE on the same port, with its own routing table |
| IPv6 | `wan6` | DHCPv6 prefix delegation over `@wan` |
| ONT management | `modem` | Existing private address on `eth0` |

## Setup order

1. [Check the handoff and back up the router](docs/prepare.md).
2. [Merge the Airtel settings into your existing configuration](config/README.md).
3. [Verify both paths and recover if necessary](docs/verify.md).

## What worked on the test line

Airtel declined the static IPv4 request during PPP negotiation. The router then saw ARP requests for the paid address on Ethernet. Assigning that address to `eth0` brought inbound test packets to the router. A source-bound HTTPS request via the Ethernet gateway showed the static public address while a regular request still showed the PPP address.

After applying the configuration, both the router and a Mac on the LAN reached the internet using the paid IPv4 address. The PPP IPv4 default stayed in table 13750. Both paths share one fibre link and this setup provides no automatic failover.

With GL.iNet Native IPv6 enabled, `wan6` obtained a WAN /128 and a separate /64 over PPPoE. The router assigned the /64 to the LAN, and Cloudflare saw the Mac using an address from that prefix. Recovery after a reboot remains untested.
