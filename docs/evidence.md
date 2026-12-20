# Why this arrangement worked on one line

The decision is whether to keep PPP after activating the paid address. The evidence below comes from captured router and client results on one bridged line. The review compared existing observations without changing a subscriber's live service.

## Competing explanations

| Model and assumption | Prediction | Evidence against it | Decision |
| --- | --- | --- | --- |
| Separate Ethernet allocation plus PPP, assuming an untagged handoff | Two simultaneous source selections yield different public IPv4 addresses | A bound request using the Ethernet route consistently fails or returns only the PPP address | Keep both if confirmed |
| Paid IPv4 via PPP negotiation alone, assuming the account has that entitlement | PPP itself obtains the paid address and ordinary traffic exits there | The tested PPP session retained a different address while Ethernet reached the internet with the paid one | Do not force IPCP on this line |
| One common upstream translation, assuming both paths share a single public mapping | Both requests show the same translated address | Distinct simultaneous results contradict that specific mapping | Do not infer the absence of all upstream NAT |
| Persistent ISP refusal of IPv6 delegation, assuming the local stack can send | No prefix even after local IPv6 works | A /64 was later delegated to LAN | Check local enablement before escalating |
| LAN advertisement failure alone, assuming WAN IPv6 works | Router has IPv6 while clients fail | Earlier router had only loopback and could not send solicitations | Start at WAN, then check LAN |

## Evidence ledger

1. **IPv4, moderate to high confidence.** ARP replies alone could be proxy ARP. The most informative comparison was a normal HTTPS request and one bound to the paid address to the same destination. Only the bound request used the temporary Ethernet host route and returned the paid address. Later the normal router and Mac tests both returned the paid address and the PPP default was in its own table. The temporary experiment and final table have different purposes. A provider could still tie both services to an active PPP session.
2. **IPv6, high confidence in a local blocker.** The vendor switch was off, PPP and LAN had IPv6 disabled and DHCPv6 failed locally. With Native enabled, WAN6 reported a /128 and a delegated /64 assigned to LAN. The Mac's externally observed address was inside that /64. Reconnection timing may also have mattered. Multiple defaults shared one PPP next hop. There was no evidence requiring manual route removal.
3. **DNS, high confidence for the sampled request only.** Automatic mode and learned resolver addresses did not establish which queries reached the ISP or why settings changed. After the global Cloudflare change the diagnostic reported DoT. No outage or fallback test was performed.

The strongest remaining test is a [planned reboot and repeat](verify.md) with a new PPP source lookup, delegated prefix comparison and [DNS check](dns.md). Inbound services, stability over renewals, tagged handoffs, other firmware and separate guest or IoT prefixes remain unverified. Do not disconnect PPP simply to test independence on a production line.
