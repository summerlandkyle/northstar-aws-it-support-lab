#Requires -RunAsAdministrator
#Requires -Modules ActiveDirectory

[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $false)]
    [string]$CsvPath = "..\data\users.csv",

    [Parameter(Mandatory = $false)]
    [string]$DomainDn = "DC=corp,DC=northstar,DC=test",

    [Parameter(Mandatory = $false)]
    [string]$CompanyOuName = "Northstar"
)

$ErrorActionPreference = "Stop"

Import-Module ActiveDirectory

if (-not (Test-Path -LiteralPath $CsvPath)) {
    throw "CSV file not found: $CsvPath"
}

$temporaryPassword = Read-Host `
    -Prompt "Enter a temporary password that meets the domain policy" `
    -AsSecureString

$companyOuDn = "OU=$CompanyOuName,$DomainDn"
$usersOuDn = "OU=Users,$companyOuDn"
$groupsOuDn = "OU=Groups,$companyOuDn"
$computersOuDn = "OU=Computers,$companyOuDn"
$disabledOuDn = "OU=Disabled Users,$companyOuDn"

function Ensure-OrganizationalUnit {
    param(
        [Parameter(Mandatory)] [string]$Name,
        [Parameter(Mandatory)] [string]$Path
    )

    $ouDn = "OU=$Name,$Path"
    $existing = Get-ADOrganizationalUnit `
        -Identity $ouDn `
        -ErrorAction SilentlyContinue

    if (-not $existing -and $PSCmdlet.ShouldProcess($ouDn, "Create OU")) {
        New-ADOrganizationalUnit `
            -Name $Name `
            -Path $Path `
            -ProtectedFromAccidentalDeletion $true
    }
}

Ensure-OrganizationalUnit -Name $CompanyOuName -Path $DomainDn
Ensure-OrganizationalUnit -Name "Users" -Path $companyOuDn
Ensure-OrganizationalUnit -Name "Groups" -Path $companyOuDn
Ensure-OrganizationalUnit -Name "Computers" -Path $companyOuDn
Ensure-OrganizationalUnit -Name "Disabled Users" -Path $companyOuDn

$users = Import-Csv -LiteralPath $CsvPath
$departments = $users.Department | Sort-Object -Unique

foreach ($department in $departments) {
    Ensure-OrganizationalUnit -Name $department -Path $usersOuDn

    $groupName = "GG_$($department)_Users"
    $existingGroup = Get-ADGroup `
        -Filter "SamAccountName -eq '$groupName'" `
        -ErrorAction SilentlyContinue

    if (-not $existingGroup -and $PSCmdlet.ShouldProcess($groupName, "Create group")) {
        New-ADGroup `
            -Name $groupName `
            -SamAccountName $groupName `
            -GroupCategory Security `
            -GroupScope Global `
            -Path $groupsOuDn `
            -Description "Northstar $department department users"
    }
}

foreach ($user in $users) {
    $userOuDn = "OU=$($user.Department),$usersOuDn"
    $displayName = "$($user.FirstName) $($user.LastName)"
    $upn = "$($user.SamAccountName)@corp.northstar.test"
    $existingUser = Get-ADUser `
        -Filter "SamAccountName -eq '$($user.SamAccountName)'" `
        -ErrorAction SilentlyContinue

    if (-not $existingUser -and $PSCmdlet.ShouldProcess($displayName, "Create user")) {
        New-ADUser `
            -Name $displayName `
            -GivenName $user.FirstName `
            -Surname $user.LastName `
            -DisplayName $displayName `
            -SamAccountName $user.SamAccountName `
            -UserPrincipalName $upn `
            -Department $user.Department `
            -Path $userOuDn `
            -AccountPassword $temporaryPassword `
            -ChangePasswordAtLogon $true `
            -Enabled $true
    }

    $groupName = "GG_$($user.Department)_Users"
    if ($PSCmdlet.ShouldProcess($user.SamAccountName, "Add to $groupName")) {
        Add-ADGroupMember `
            -Identity $groupName `
            -Members $user.SamAccountName `
            -ErrorAction Stop
    }
}

Write-Host "Provisioning complete. Validate users and group membership before continuing."

