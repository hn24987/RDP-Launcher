$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'This integration check requires Windows.' }

# Execute the policy block from the shipped workflow itself, so this checks the
# configuration that the RDP runner uses rather than a duplicate policy fixture.
$workflow = Get-Content (Join-Path $PSScriptRoot '../.github/workflows/main.yml') -Raw
$start = $workflow.IndexOf('          $policy = Join-Path')
if ($start -lt 0) { throw 'RDP password policy block was not found.' }
$end = $workflow.IndexOf('          $plainPassword =', $start)
if ($start -lt 0 -or $end -le $start) { throw 'RDP password policy block was not found.' }
$block = $workflow.Substring($start, $end - $start) -replace '(?m)^          ', ''
& ([scriptblock]::Create($block))

# Exercise the exact membership block used by the workflow, using an isolated
# random account. Do not enable RDP, connect to Tailscale or start a session.
$start = $workflow.IndexOf('          # RDP group membership:')
if ($start -lt 0) { throw 'RDP group membership block was not found.' }
$end = $workflow.IndexOf("          Set-ItemProperty 'HKLM:", $start)
if ($end -le $start) { throw 'RDP group membership block has no end.' }
$membershipBlock = $workflow.Substring($start, $end - $start) -replace '(?m)^          ', ''

$name = 'RdpPwdTest' + [Guid]::NewGuid().ToString('N').Substring(0, 8)
try {
    foreach ($value in @('123456', 'a')) {
        $password = ConvertTo-SecureString $value -AsPlainText -Force
        $rdpUser = New-LocalUser -Name $name -Password $password -AccountNeverExpires
        if (-not $rdpUser.Enabled) { throw 'Test account is not enabled.' }
        & ([scriptblock]::Create($membershipBlock))
        foreach ($groupSid in @('S-1-5-32-555', 'S-1-5-32-544')) {
            if (-not (Get-LocalGroupMember -SID $groupSid | Where-Object { $_.SID -eq $rdpUser.SID })) {
                throw "Test account is missing membership in $groupSid."
            }
        }
        Remove-LocalUser -Name $name
    }
    Write-Host 'PASS: Default and one-character passwords; Remote Desktop Users and Administrators membership.'
}
finally {
    if (Get-LocalUser -Name $name -ErrorAction SilentlyContinue) { Remove-LocalUser -Name $name }
}
