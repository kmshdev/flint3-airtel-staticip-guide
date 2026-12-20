# Optional Cloudflare DNS

First [verify routing](verify.md). On the tested GL.iNet app the DNS page initially showed Automatic and provider-supplied IPv4 and IPv6 resolvers. The WAN status page may continue listing those after a global override.

1. In the app open **DNS** or use **Network → DNS** in the 4.10-era web panel. Select **Encrypted DNS → Cloudflare → DNS over TLS → Standard**. Leave Native IPv6 and the WAN addresses unchanged.
2. The tested setup enabled **DNS Rebinding Attack Protection** and **Override DNS Settings for All Clients**. Rebinding protection can break private DNS responses. The override captures ordinary unencrypted DNS and may disrupt clients using a local resolver. Review those tradeoffs before enabling either. **Allow Custom DNS to Override VPN DNS** was off so VPN DNS could take precedence.
3. Tap **Submit** or **Apply** and reopen the page. Visit [Cloudflare Help](https://1.1.1.1/help) from a client using router DNS. For an isolated test use a browser without custom secure DNS, VPN or Private Relay. Restore any temporarily changed privacy settings afterwards.
4. The observed test showed Cloudflare connected and DoT Yes, DoH No, WARP No. A device using its own DoH or Private Relay can differ. A browser result cannot exclude fallback or prove every app uses the router. A public IP trace tests egress only.

For selected devices, Cloudflare's DNS-only HTTPS mode sends DNS directly over DoH. Leave the router on DoT for other clients. Private Relay can change the Safari IP seen by sites. For a site requiring the paid IP, use Safari’s per-site **Show IP Address** when appropriate.

If resolution stops working, restore the previously recorded DNS settings. Automatic can resume provider DNS. Recheck local names, VPN names and both address families.

See [GL.iNet DNS](https://docs.gl-inet.com/router/en/4/interface_guide/dns/), [Native IPv6](https://docs.gl-inet.com/router/en/4/interface_guide/ipv6/), [Cloudflare modes](https://developers.cloudflare.com/warp-client/warp-modes/) and [Apple’s exceptions](https://support.apple.com/en-us/102022).
