# SSH-first setup

Start with [preparation](prepare.md) and [before checks](diagnostics.md). Direct edits have no timed rollback. Use this path only with local recovery access, a downloaded backup and no other editor or app making changes. If unsure, use [LuCI](panel.md).

Use the [reference](../config/README.md) alongside these steps. In `vi`, press `i` to edit, Escape then `:wq` to save or Escape then `:q!` to discard. Keep all unrelated options and lists. Stop on any failure. Never paste a complete export into the terminal or replace whole files with snippets.

1. In `vi /etc/config/network` add only the new `airtel4` section from section 2 with an extra `option auto '0'`. Leave it down. In `vi /etc/config/firewall`, append `list network 'airtel4'` inside the existing WAN zone and add the separate NAT section from section 1. Use the correct substituted values. Verify with `uci -q get network.airtel4.auto` (expect 0), `fw4 check` and `fw4 print`. Do not reload networking yet.
2. Confirm the generated match, order and zone coverage. Run `/etc/init.d/firewall reload` then `nft list chain inet fw4 srcnat_wan`. The tested WAN zone already covered the device through the modem interface. If the rule is missing or different, stop and restore.
3. Edit `/etc/config/network` again. Remove only the temporary auto flag, add the route from section 2 and merge section 3 into existing sections. Set `option ip6assign '64'` inside `lan` and retain or extend its prefix classes as directed. Merge section 4 in `vi /etc/config/dhcp`. Check syntax locally before reload.

```sh
uci show network >/dev/null && uci show firewall >/dev/null &&
    uci show dhcp >/dev/null && fw4 check
```

4. After all checks pass, run `/etc/init.d/network reload`, wait for PPP to reconnect and run `/etc/init.d/firewall reload`. Check the [IPv4 results](verify.md) immediately. If incorrect, restore the private archive from LuCI.
5. Apply section 5 in the vendor panel. Run `/etc/init.d/odhcpd reload` if already running. [Verify the client and router](verify.md), then optionally [configure DNS](dns.md).

If an edit fails before reload, the files are still changed on disk. Restore them before rebooting. A UCI revert cannot undo a direct file edit.
