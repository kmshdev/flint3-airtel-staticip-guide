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
