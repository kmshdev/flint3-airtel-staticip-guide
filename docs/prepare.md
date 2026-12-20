# Before changing the WAN

Connect a computer to the main LAN, preferably by cable. Keep local access to LuCI throughout the change. A WAN reload may interrupt internet access.

## First sign-in

1. Connect to a LAN port on your own Flint 3. Open the current LAN gateway in a fresh browser window (factory default `http://192.168.8.1`). Complete the language and admin password prompts on a new unit. On a configured router use the existing admin password. Stop if ownership or the device identity is uncertain.
2. Open **System → Advanced Settings → Go To LuCI**. Sign in as `root` using the router admin password. If LuCI is unavailable, stop before making changes.
3. For shell checks, open Terminal on the LAN computer and run `ssh root@192.168.8.1`, substituting your gateway. Verify the host key against a trusted record or local console before accepting it. Stop on a mismatch. Enter the password at the prompt. Keep remote WAN administration off.
4. If starting from factory settings, first connect the bridged ONT to WAN. Under **Internet → Ethernet**, choose PPPoE and enter the ISP login locally. Confirm the router is online and a LAN client can browse. If PPP already works, leave it alone.

Keep a local copy of this guide before reloading the WAN. Never post the archive, raw command output or login details.

## Check the physical handoff

On the tested line the ONT handled the provider VLAN. Both IPoE and PPPoE worked on plain `eth0`. Leave the ONT, port MAC and tested MTU settings alone. If your router receives tagged frames, establish the correct device with your provider first.

Obtain the assigned static IPv4 address and gateway from Airtel. Keep the working PPPoE login on the router. The PPP peer and the static gateway can be different even when they share a MAC address.

## Save a recovery copy

In LuCI, use **System → Backup / Flash Firmware → Generate archive**. Download the archive to a private location on your computer. It contains credentials. Record the current LAN address and make sure the backup is readable before continuing.

## Check the starting interfaces

In LuCI open **Network → Interfaces**. Look for `wan` (PPPoE), `wan6` (DHCPv6 on `@wan`, possibly stopped) and `modem` (the ONT management network). Take the backup above before changing anything.

- If `modem` is missing, first confirm the ONT management IP and subnet locally. Only on the confirmed untagged handoff, add a static interface named `modem` on the WAN Ethernet device. Give it an unused private address in that subnet, distinct from the ONT and outside any DHCP pool. Leave gateway and DNS blank, keep the DHCP server disabled and assign it to the existing WAN firewall zone. Never bridge it to LAN. Stop if the subnet overlaps a local network. Apply with rollback and confirm ONT access and ordinary PPP internet access.
- If `wan6` is missing, check the vendor Native IPv6 setting in [section 5](../config/README.md#5-enable-ipv6-in-the-glinet-admin-panel) first. If the firmware created a differently named DHCPv6 client, stop and map the differences before proceeding. Never run two clients on the same PPP session.
- Confirm a single WAN firewall zone protects `wan`, `wan6` and `modem`. If you had to prepare the baseline, save a second backup before adding the paid address.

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

For a summary without printing addresses, use the [before check](diagnostics.md). If the split already exists, skip setup and [verify](verify.md). Otherwise choose [panel](panel.md) or [shell](shell.md).

See GL.iNet’s guides to [admin access](https://docs.gl-inet.com/router/en/4/faq/cannot_access_web_admin_panel/) and [opening LuCI](https://docs.gl-inet.com/router/en/4/interface_guide/advanced_settings/).
