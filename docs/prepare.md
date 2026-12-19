# Before changing the WAN

Connect a computer to the main LAN, preferably by cable. Keep local access to LuCI throughout the change. A WAN reload may interrupt internet access.

## Check the physical handoff

On the tested line the ONT handled the provider VLAN. Both IPoE and PPPoE worked on plain `eth0`. Leave the ONT, port MAC and tested MTU settings alone. If your router receives tagged frames, establish the correct device with your provider first.

Obtain the assigned static IPv4 address and gateway from Airtel. Keep the working PPPoE login on the router. The PPP peer and the static gateway can be different even when they share a MAC address.

## Record the baseline

Run these read-only checks in the router SSH session.

```sh
ip -4 addr show dev eth0
ip -4 addr show dev pppoe-wan
ip -4 rule show
ip -4 route show table all
ip -6 route show default
uci get network.wan.proto
uci get network.wan.device
nft list chain inet fw4 srcnat_wan
```

Continue if `wan` uses PPPoE on `eth0`, table 13750 is unused and the modem management subnet matches the example or has been substituted. Check for existing policy routing, VPN and multi-WAN rules that could override this design. Remove only temporary test rules you recognize.

## Save a recovery copy

In LuCI, use **System → Backup / Flash Firmware → Generate archive**. Download the archive to a private location on your computer. It contains credentials. Record the current LAN address and make sure the backup is readable before continuing.

Use the [configuration examples](../config/README.md) as a checklist. Keep your actual router export outside the repository.
