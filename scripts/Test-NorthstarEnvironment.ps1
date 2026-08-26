[CmdletBinding()]
param(
    [string]$DomainName = "corp.northstar.test",
    [string]$DomainController = "DC01",
    [string]$SharePath = "\\DC01\Company"
)

$tests = [System.Collections.Generic.List[object]]::new()

function Add-TestResult {
    param(
        [string]$Test,
        [bool]$Passed,
        [string]$Details
    )

    $tests.Add([pscustomobject]@{
        Test = $Test
        Passed = $Passed
        Details = $Details
    })
}

try {
    $dnsResult = Resolve-DnsName -Name $DomainName -ErrorAction Stop
    Add-TestResult -Test "Domain DNS resolution" -Passed $true `
        -Details ($dnsResult.IPAddress -join ", ")
}
catch {
    Add-TestResult -Test "Domain DNS resolution" -Passed $false `
        -Details $_.Exception.Message
}

try {
    $ldap = Test-NetConnection -ComputerName $DomainController -Port 389 `
        -WarningAction SilentlyContinue
    Add-TestResult -Test "LDAP TCP 389" -Passed $ldap.TcpTestSucceeded `
        -Details "Remote address: $($ldap.RemoteAddress)"
}
catch {
    Add-TestResult -Test "LDAP TCP 389" -Passed $false `
        -Details $_.Exception.Message
}

try {
    $smb = Test-NetConnection -ComputerName $DomainController -Port 445 `
        -WarningAction SilentlyContinue
    Add-TestResult -Test "SMB TCP 445" -Passed $smb.TcpTestSucceeded `
        -Details "Remote address: $($smb.RemoteAddress)"
}
catch {
    Add-TestResult -Test "SMB TCP 445" -Passed $false `
        -Details $_.Exception.Message
}

try {
    $shareAvailable = Test-Path -LiteralPath $SharePath
    Add-TestResult -Test "Company share path" -Passed $shareAvailable `
        -Details $SharePath
}
catch {
    Add-TestResult -Test "Company share path" -Passed $false `
        -Details $_.Exception.Message
}

$tests | Format-Table -AutoSize

if ($tests.Passed -contains $false) {
    throw "One or more environment checks failed."
}

