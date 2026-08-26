# INC-003 - Domain Resources Cannot Be Found

| Field | Value |
| --- | --- |
| Priority | P2 - authentication and shared resources affected on one endpoint |
| User report | "I can reach the internet, but the domain and Company share are unavailable." |
| Intended fault | Change `CLIENT01` preferred DNS from `10.20.10.10` to the VPC resolver `10.20.0.2`. |
| Success condition | Identify DNS as the cause, restore domain DNS, and validate name resolution and service ports. |

## Triage record

- Start time: August 26, 2026 - controlled lab exercise
- Affected device: CLIENT01
- Internet connectivity: External DNS resolution continued through the VPC resolver.
- Domain name resolution: `DC01.corp.northstar.test` failed while CLIENT01 used `10.20.0.2`.
- Direct private-IP connectivity: TCP 53 and TCP 389 to `10.20.10.10` succeeded, isolating the problem from routing and host availability.

## Diagnostic evidence

```powershell
Get-DnsClientServerAddress -AddressFamily IPv4
Resolve-DnsName DC01.corp.northstar.test -Type A
Resolve-DnsName _ldap._tcp.dc._msdcs.corp.northstar.test -Type SRV
Test-NetConnection 10.20.10.10 -Port 53
Test-NetConnection 10.20.10.10 -Port 389
```

External resolution proved that CLIENT01 could reach a recursive resolver, but it did not prove that the selected resolver hosted the private Active Directory zone. Direct-IP port tests showed that DC01 and its services were reachable even while its FQDN failed.

## Root cause

CLIENT01 was configured to use the VPC resolver `10.20.0.2`, which resolved public names but did not host the `corp.northstar.test` Active Directory zone.

## Resolution

Restored CLIENT01's preferred DNS server to `10.20.10.10`, then ran `Clear-DnsClientCache` and `Register-DnsClient`.

## Validation

- [x] DC01 resolved to `10.20.10.10`.
- [x] The LDAP SRV record resolved to `dc01.corp.northstar.test`.
- [x] LDAP TCP 389 and the domain secure channel succeeded.
- [x] `\\DC01\Company` opened by name.
- [x] External Microsoft DNS resolution succeeded through DC01's forwarder.

## Prevention or knowledge-base note

Configure domain members to use only Active Directory DNS servers and use those servers' forwarders for external queries.
