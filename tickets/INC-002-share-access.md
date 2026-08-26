# INC-002 - Access Denied to Company Share

| Field | Value |
| --- | --- |
| Priority | P3 - one user affected |
| User report | "My teammate can open the Company drive, but I get Access Denied." |
| Intended fault | Remove the test user from the authorized role group. |
| Success condition | Restore role-appropriate access through group membership, not direct user permission. |

## Triage record

- Start time: August 25, 2026 - controlled lab exercise
- Affected user/device: `NORTHSTAR\jlee` on CLIENT01
- Share path: `\\DC01\Company`
- Comparison user: `NORTHSTAR\mchen`, whose authorized Sales access was already validated
- Scope confirmed: One Sales user was affected; the share, NTFS ACL, and other users' role-based behavior remained correct.

## Diagnostic evidence

```powershell
Get-ADPrincipalGroupMembership jlee
Get-SmbShareAccess -Name Company
icacls C:\Shares\Company
New-PSDrive -Name J -PSProvider FileSystem `
    -Root "\\DC01\Company" -Credential $JLeeCredential
```

- Share permission was assigned to the resource group `FS_Company_RW`, not directly to Jordan.
- NTFS Modify permission also followed `FS_Company_RW`, so the folder ACL was not the fault.
- `Get-ADPrincipalGroupMembership` showed that Jordan had only `Domain Users` after the controlled removal and was missing `GG_Sales_Users`.
- A fresh `J:` connection with Jordan's credential reproduced `Access is denied`.

## Root cause

Jordan was missing from `GG_Sales_Users`, so he did not inherit Company-share access through the nested `FS_Company_RW` resource group.

## Resolution

Added `jlee` back to `GG_Sales_Users`, removed the failed temporary drive, and created a fresh authenticated `J:` connection so the updated membership was evaluated during a new network logon.

## Validation

- [x] Jordan created and modified `jlee-inc002-test.txt` after the repair.
- [x] The prior IT-user test remained denied as designed.
- [x] No direct user ACL or share permission was added.
- [x] `GG_Sales_Users` membership was present in the final state.
- [x] The temporary file and drive were removed, and `ChangePasswordAtLogon` was restored.

## Prevention or knowledge-base note

Troubleshoot all three authorization layers separately—share permission, NTFS permission, and effective group membership—before editing ACLs.
