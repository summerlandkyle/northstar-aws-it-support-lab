# Northstar AWS Windows Support Lab

An AWS-hosted Windows support environment built for a fictional small business. This project demonstrates hands-on administration and troubleshooting across AWS networking, Windows Server, Active Directory, DNS, Group Policy, file permissions, PowerShell, monitoring, and incident response.

## Project summary

I designed and built a two-server Windows domain in a custom AWS VPC, administered it without exposing public RDP, automated user provisioning, implemented role-based file access, configured monitoring, and documented four controlled break/fix incidents.

| Area | Verified result |
| --- | --- |
| AWS infrastructure | Custom `10.20.0.0/16` VPC, public subnet, route table, internet gateway, IAM role, and EC2 security group |
| Windows domain | `corp.northstar.test` forest with DC01 providing AD DS, DNS, and file services |
| Identity | Eight custom OUs, six fictional users, three department groups, and one resource-access group |
| Endpoint | CLIENT01 joined to the domain with a healthy secure channel |
| File access | `\\DC01\Company` protected with nested group-based share and NTFS permissions |
| Group Policy | Authorized users receive the Company share as drive `S:` |
| Secure administration | Both servers managed through AWS Systems Manager Fleet Manager with no public inbound RDP |
| Monitoring | Two CloudWatch `StatusCheckFailed` alarms configured with SNS notification |
| Troubleshooting | Four incidents reproduced, diagnosed, repaired, validated, and documented |
| Automation | PowerShell/CSV user provisioning and a reusable environment-validation script |

## Technologies used

- **AWS:** EC2, VPC, IAM, Systems Manager Fleet Manager, CloudWatch, SNS
- **Microsoft:** Windows Server 2022, Active Directory Domain Services, DNS, Group Policy
- **Administration:** PowerShell, SMB shares, NTFS permissions, security groups
- **Networking:** IPv4 subnetting, DNS forwarding, TCP/IP testing, ports 53, 389, and 445

## Lab environment

| Component | Configuration and purpose |
| --- | --- |
| AWS Region | US East (Ohio), `us-east-2` |
| VPC | `northstar-lab-vpc`, `10.20.0.0/16` |
| Subnet | `northstar-lab-public-a`, `10.20.10.0/24` |
| DC01 | Windows Server 2022 at `10.20.10.10`; AD DS, DNS, and Company file share |
| CLIENT01 | Windows Server 2022 at `10.20.10.20`; domain-member test system |
| Domain | `corp.northstar.test` with NetBIOS name `NORTHSTAR` |
| Administration | AWS Systems Manager Fleet Manager using an EC2 IAM role |
| Security | Self-referencing domain security group with no public inbound RDP |
| Monitoring | CloudWatch status-check alarm for each EC2 instance with SNS notification |

CLIENT01 used DC01 for Active Directory DNS and domain services. DC01 forwarded external DNS requests to the VPC resolver. Both instances were administered through Systems Manager instead of public TCP 3389.

## Security design

- Used a non-root IAM identity with MFA for normal AWS administration.
- Assigned an EC2 IAM role with Systems Manager permissions to both instances.
- Used Fleet Manager instead of exposing RDP to the public internet.
- Allowed domain traffic through a security-group self-reference rather than a public source.
- Granted file access through nested security groups rather than direct user permissions.
- Kept credentials out of the repository; the provisioning script requests a temporary password as a secure string.
- Sanitized evidence to remove account identifiers, public IP addresses, credentials, and personal notification details.

## Implementation

### Active Directory and DNS

- Created the `corp.northstar.test` forest with NetBIOS name `NORTHSTAR`.
- Configured DC01 as the domain controller and DNS server at `10.20.10.10`.
- Configured DNS forwarding to the VPC resolver at `10.20.0.2`.
- Created the Northstar OU hierarchy for Users, Groups, Computers, Disabled Users, Sales, Operations, and IT.
- Joined CLIENT01 to the domain and validated its machine secure channel.

### Identity and access

- Provisioned six fictional users and three department groups from [`data/users.csv`](data/users.csv).
- Used [`New-NorthstarLabUsers.ps1`](scripts/New-NorthstarLabUsers.ps1) to create OUs, users, groups, and memberships.
- Nested authorized department groups into `FS_Company_RW`.
- Applied share and NTFS permissions to the resource group instead of individual users.
- Verified an authorized Sales user could create and modify files while an unauthorized IT user received `Access is denied`.

### Group Policy and monitoring

- Created the **Northstar Company Drive** GPO to map `S:` to `\\DC01\Company` for authorized users.
- Verified application with `gpresult` and confirmed the mapped drive on CLIENT01.
- Configured one EC2 status-check alarm for each server and connected alarm actions to SNS.

## Evidence

### Core environment

#### Active Directory and DNS health

![AD domain, services, DNS record, and passing domain-controller tests](evidence/04-ad-dns-health.png)

The domain reports `corp.northstar.test`, AD Web Services, DNS, and NTDS are running, DC01 resolves to `10.20.10.10`, and the connectivity, advertising, and services health tests pass.

#### Domain membership and secure channel

![CLIENT01 domain membership and secure channel](evidence/05-client-domain-join.png)

CLIENT01 reports membership in `corp.northstar.test`, and `Test-ComputerSecureChannel` confirms that its relationship with the domain is healthy.

#### Organizational units and users

![Northstar organizational units and users in Active Directory Users and Computers](evidence/06-ad-ou-users.png)

The custom Northstar hierarchy separates users, groups, computers, disabled users, and department OUs. The selected Sales OU shows two of the users created through the CSV-driven workflow.

#### Role-based Company share access

![Authorized Company share write and expected unauthorized access denial](evidence/07-share-access-validation.png)

The authorized Sales credential successfully reads and writes to the Company share. The IT test credential receives the expected denial, demonstrating that access follows group membership.

#### Group Policy drive mapping

![Applied Company Drive GPO and mapped S drive](evidence/08-gpo-drive-map.png)

The Sales user receives drive `S:` mapped to `\\DC01\Company`, reads the welcome file, and shows **Northstar Company Drive** under applied Group Policy Objects.

#### CloudWatch monitoring

![Healthy CloudWatch alarms for both Windows instances](evidence/09-cloudwatch-alarms.png)

Both EC2 instances have healthy `StatusCheckFailed` alarms with actions enabled and two datapoints evaluated within ten minutes.

#### No-public-RDP boundary

![Self-referencing domain security group with no public RDP rule](evidence/15-security-group-no-public-rdp.png)

The domain security group contains one self-referencing inbound rule, permitting traffic between group members without exposing TCP 3389 to a public CIDR.

#### Systems Manager managed nodes

![DC01 and CLIENT01 online in Systems Manager Fleet Manager](evidence/16-fleet-manager-managed-nodes.png)

DC01 and CLIENT01 are running as online Windows managed nodes, demonstrating agent-based administration without public RDP.

## Controlled incidents

The lab included four deliberately introduced faults. Each ticket records the symptom, diagnostic process, root cause, repair, and validation.

### INC-001: Account lockout

![Locked user before repair and unlocked user after repair](evidence/10-inc001-account-lockout-resolution.png)

Five invalid attempts locked a standard user under the configured domain policy. I confirmed the account remained enabled, identified the locked state, unlocked only the affected user, validated the correct credential, and preserved the five-attempt policy. [Read the incident record](tickets/INC-001-account-lockout.md).

### INC-002: Missing share access

![Restored file creation and modification after group repair](evidence/11-inc002-share-access-restored.png)

A Sales user lost access after being removed from the authorized department group. I verified the share and NTFS ACLs, identified the missing membership, restored the group relationship, started a new authenticated share connection, and confirmed file creation and modification. [Read the incident record](tickets/INC-002-share-access.md).

### INC-003: Incorrect DNS client configuration

![Correct AD DNS and service validation after DNS repair](evidence/12-inc003-dns-repair-validation.png)

CLIENT01 could resolve public names but not domain resources while using the VPC resolver directly. Direct-IP tests proved DC01 and its services were reachable. Restoring CLIENT01 to AD DNS repaired LDAP discovery, share access, external forwarding, and the secure channel. [Read the incident record](tickets/INC-003-dns-failure.md).

### INC-004: Security-group connectivity failure

![DNS LDAP and SMB failures before repair and successes afterward](evidence/13-inc004-security-group-repair.png)

CLIENT01 remained healthy in EC2 and online in Systems Manager while DNS, LDAP, and SMB connections to DC01 failed. Comparing the instance security-group associations identified the missing authorized group. Restoring it changed ports 53, 389, and 445 from failed to successful. [Read the incident record](tickets/INC-004-security-group.md).

## Final validation

![Final PowerShell validation showing all tests passed](evidence/14-final-environment-validation.png)

[`Test-NorthstarEnvironment.ps1`](scripts/Test-NorthstarEnvironment.ps1) confirmed domain DNS resolution, LDAP TCP 389, SMB TCP 445, and Company-share availability after all repairs.

## Repository structure

```text
.
|-- README.md
|-- data/
|   `-- users.csv
|-- evidence/
|   `-- 13 sanitized PNG files
|-- scripts/
|   |-- New-NorthstarLabUsers.ps1
|   `-- Test-NorthstarEnvironment.ps1
`-- tickets/
    |-- INC-001-account-lockout.md
    |-- INC-002-share-access.md
    |-- INC-003-dns-failure.md
    `-- INC-004-security-group.md
```

## Script usage

Run the provisioning script from an elevated PowerShell session on a domain controller with the Active Directory module available:

```powershell
Set-Location C:\NorthstarLab\scripts
.\New-NorthstarLabUsers.ps1 -CsvPath "..\data\users.csv"
```

The script prompts for a policy-compliant temporary password as a secure string. Use `-WhatIf` first when testing changes.

Run the validation script from the domain member after the environment is configured:

```powershell
Set-Location C:\NorthstarLab\scripts
.\Test-NorthstarEnvironment.ps1
```

## Key lessons

- A healthy EC2 instance and an online management agent do not prove that application ports are allowed.
- Domain members must use Active Directory DNS; public-name resolution alone does not prove domain DNS is correct.
- Share permissions, NTFS permissions, and group membership must be validated as separate authorization layers.
- Repeating the same tests before and after a repair produces stronger evidence than relying on a single successful command.

## Cost and cleanup

The EC2 instances were stopped between work sessions to control compute charges. After the final validation and evidence capture, the remaining resources were left stopped pending repository backup. EBS volumes and other retained resources can continue to incur charges and should be deleted after the backup is confirmed.

> This environment used fictional users and a non-production domain. It was created solely as a controlled learning and portfolio project.
