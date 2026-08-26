# INC-004 - AWS Network Control Blocks Domain Traffic

| Field | Value |
| --- | --- |
| Priority | P2 - member server cannot contact domain services |
| User report | "CLIENT01 is online in AWS, but domain authentication and the file share time out." |
| Intended fault | Attach a temporary security group to `CLIENT01` that lacks the domain security group's self-referencing inbound rule, then remove the working group. Keep outbound Systems Manager connectivity available. |
| Success condition | Use host and AWS evidence to identify the security-group path, restore only the correct group, and validate domain traffic. |

## Safety control

Before changing the security-group association, I confirmed that `CLIENT01` was online in Systems Manager and kept the EC2 console available so the original group could be restored immediately if the management channel disconnected.

## Triage record

- Start time: August 26, 2026 - controlled lab exercise
- EC2 status checks: Passed throughout the incident
- Systems Manager status: CLIENT01 remained online through its outbound SSM channel
- Source and destination security groups: CLIENT01 used temporary `northstar-inc004-blocked-sg`; DC01 retained `northstar-domain-sg`.
- Failed ports/tests: New TCP connections from CLIENT01 to DC01 failed on DNS 53, LDAP 389, and SMB 445.

## Diagnostic evidence

Host tests:

```text
Test-NetConnection 10.20.10.10 -Port 53
Test-NetConnection 10.20.10.10 -Port 389
Test-NetConnection 10.20.10.10 -Port 445
```

AWS checks:

- EC2 status checks remained healthy.
- Systems Manager continued to report the node online.
- CLIENT01's network interface showed the temporary security-group association.
- DC01's `northstar-domain-sg` inbound rule allowed traffic only from members of that same group.

The EC2 status checks verified instance and AWS-host health, while Fleet Manager verified the outbound management channel. Neither test evaluated whether DC01's inbound security group accepted new domain-service traffic from CLIENT01's current security group.

## Root cause

CLIENT01's working `northstar-domain-sg` association was replaced by a temporary group that was not authorized by DC01's self-referencing inbound rule.

## Resolution

Reattached `northstar-domain-sg` to CLIENT01, removed `northstar-inc004-blocked-sg`, and preserved the original self-referencing inbound rule.

## Validation

- [x] DNS TCP 53 changed from `False` to `True`.
- [x] LDAP TCP 389 changed from `False` to `True`.
- [x] SMB TCP 445 changed from `False` to `True`.
- [x] DC01 name resolution, the Company share, and the secure channel succeeded.
- [x] The final inbound-rule review showed no public RDP rule.
- [x] `northstar-inc004-blocked-sg` was deleted.

## Prevention or knowledge-base note

Review the complete security-group association before saving network changes, then validate the specific application ports instead of relying only on EC2 health status.
