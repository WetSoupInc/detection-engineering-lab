# Scripts

## Invoke-DetectionTest.ps1

Checks whether a detection actually fires, without me clicking through Splunk.

1. Runs Atomic Red Team test T1136.001-4 (creates a local account with `net user /add`)
2. Asks Splunk through its REST API (port 8089) whether the account-creation detection (event 4720) found anything since the test started
3. Checks every 10 seconds for up to 3 minutes, since logs take a moment to arrive
4. Prints PASS or FAIL and adds a row to `results.csv`
5. Removes the test account, even if something fails along the way

**Run it** on WIN-CLIENT, in an admin PowerShell window:

```powershell
Set-ExecutionPolicy Bypass -Scope Process
.\Invoke-DetectionTest.ps1
```

It prompts for the Splunk login each time. No credentials are stored in the script or the repo.

**Checked both ways:** it reports PASS when the test runs, and FAIL when the search can't match (tested by changing the event code to one that doesn't exist).

**Limitations**
- **Certificate checking is off for the script's session.** Splunk uses a self-signed certificate, and Windows PowerShell 5.1 has no simple switch to skip the check. Production would use a certificate from an internal CA, or pin Splunk's certificate.
- **One test, one detection.** The next step is a list of tests and detections the script loops through.
- **It measures whether the detection fired, not whether the attack worked.** A failed `net user /add` still produces a 4720 (followed by a 4726 deletion), so the detection fires either way.
- **The login is prompted**, so it can't run unattended on a schedule. That would need a secrets store.

**Other scripts**
- `New-LabUsers.ps1`: creates the lab OUs, groups and test users on DC01 from `users.csv`. See [DC01](../docs/02-active-directory.md).
