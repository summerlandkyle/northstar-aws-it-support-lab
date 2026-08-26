# INC-001 - User Cannot Sign In

| Field | Value |
| --- | --- |
| Priority | P3 - one user affected |
| User report | "I changed my password and now I cannot sign in." |
| Intended fault | Lock a standard user account with repeated incorrect passwords. |
| Success condition | Restore access without changing unrelated accounts or disabling the policy. |

## Safety control

The scenario used a fictional standard user. Domain administrator accounts were excluded from the lockout test.

## Triage record

- Start time: August 25, 2026 - controlled lab exercise
- Affected user/device: `NORTHSTAR\ebrooks`; authentication tested against DC01
- Exact error: The enabled account rejected the known-good credential because `LockedOut` was `True`.
- Recent change: Five consecutive invalid authentication attempts were generated after configuring the domain lockout threshold.
- Scope confirmed: One standard user was affected; administrative and other lab accounts remained available.

## Diagnostic evidence

```powershell
Get-ADDefaultDomainPasswordPolicy |
    Format-List LockoutThreshold,LockoutDuration,LockoutObservationWindow

Get-ADUser ebrooks `
    -Properties LockedOut,Enabled,PasswordLastSet,LastBadPasswordAttempt
```

- The account was enabled, which ruled out administrative disablement.
- `LockedOut: True` and a current `LastBadPasswordAttempt` identified the immediate failure state.
- The active policy showed a threshold of five attempts with 15-minute duration and observation windows.
- A before/after object captured `LockedOut: True` before repair and `False` afterward.

## Root cause

Five consecutive invalid authentication attempts exceeded the domain threshold and locked `ebrooks`.

## Resolution

Ran `Unlock-ADAccount -Identity ebrooks`; no password reset was required during resolution, and the domain lockout policy remained enabled.

## Validation

- [x] The known-good user credential was accepted after the unlock.
- [x] The five-attempt domain lockout policy remained active.
- [x] No administrator password was shared.
- [x] No resolution-time password reset was necessary.
- [x] `ChangePasswordAtLogon` was restored for the temporary lab credential.

## Prevention or knowledge-base note

After a password change, update stored credentials in mapped drives, services, scheduled tasks, and Credential Manager so stale passwords do not repeatedly trigger lockout.
