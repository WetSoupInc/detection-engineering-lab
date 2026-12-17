<#
Invoke-DetectionTest.ps1
Runs Atomic Red Team test T1136.001-4 (create a local account with net user /add),
checks whether the account-creation detection (Security event 4720) fired in Splunk,
and records PASS or FAIL in results.csv next to this script.

Lab use only. Run on WIN-CLIENT in an admin PowerShell window:
    Set-ExecutionPolicy Bypass -Scope Process
    .\Invoke-DetectionTest.ps1
#>

Import-Module "C:\AtomicRedTeam\invoke-atomicredteam\Invoke-AtomicRedTeam.psd1" -Force

# LAB ONLY: Splunk uses a self-signed certificate, so certificate checking is
# turned off for this session. Production would use a certificate from an
# internal CA, or pin Splunk's certificate thumbprint.
if (-not ([System.Management.Automation.PSTypeName]'TrustAllCertsPolicy').Type) {
    Add-Type @"
using System.Net;
using System.Security.Cryptography.X509Certificates;
public class TrustAllCertsPolicy : ICertificatePolicy {
    public bool CheckValidationResult(ServicePoint sp, X509Certificate cert, WebRequest req, int problem) { return true; }
}
"@
}
[System.Net.ServicePointManager]::CertificatePolicy = New-Object TrustAllCertsPolicy
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12

# Splunk login is prompted for each run. Nothing is stored in this file.
$cred   = Get-Credential -Message "Splunk login"
$uri    = "https://172.16.10.20:8089/services/search/jobs/export"
$search = 'search index=windows source="WinEventLog:Security" EventCode=4720 | stats count'

# Throwaway password for the test account only (deleted by cleanup).
# Must meet the password policy and be 14 characters or fewer, or net user
# stops to ask a Y/N question and the test times out.
$testArgs = @{ password = "Str0ng-Pass!" }

try {
    # Clear leftovers, mark the start, run the test
    Invoke-AtomicTest T1136.001 -TestNumbers 4 -Cleanup
    $start = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    Invoke-AtomicTest T1136.001 -TestNumbers 4 -InputArgs $testArgs

    # Ask Splunk every 10 seconds, for up to 3 minutes
    # latest_time is "+1d" because Splunk's clock runs behind the event timestamps
    $body = @{ search = $search; output_mode = "json"; earliest_time = $start; latest_time = "+1d" }
    $count = 0
    $deadline = (Get-Date).AddMinutes(3)
    while ($count -eq 0 -and (Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 10
        $response = Invoke-RestMethod -Method Post -Uri $uri -Credential $cred -Body $body
        $count = [int]$response.result.count
    }

    # Decide and record
    if ($count -ge 1) { $result = "PASS" } else { $result = "FAIL" }
    Write-Host "T1136.001 test 4 | 4720 detection | $result (count: $count)"

    [PSCustomObject]@{
        Date      = Get-Date -Format "yyyy-MM-dd HH:mm"
        Technique = "T1136.001"
        Test      = 4
        Detection = "Account created (4720)"
        Result    = $result
        Count     = $count
    } | Export-Csv -Path "$PSScriptRoot\results.csv" -Append -NoTypeInformation
}
finally {
    # Always remove the test account, even if something above failed
    Invoke-AtomicTest T1136.001 -TestNumbers 4 -Cleanup
}
