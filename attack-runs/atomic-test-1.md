# Attack run: 2026-12-11, T1059.001 test 15

## Setup
- **Technique:** T1059.001, PowerShell
- **Atomic test:** 15, ATHPowerShellCommandLineParameter -EncodedCommand parameter variations
- **Host:** WIN-CLIENT
- **Snapshot before run:** `client-baseline-atomic-ready`, plus the AtomicTestHarnesses module installed afterward (the test's prerequisite, installed with egress temporarily on)
- **Egress toggle:** Off during the runs
- **Time started:** [confirm: Splunk shows the first encoded launch at 19:45:52, so check which time zone your Splunk display uses before writing a local time]

## What the test does
In simple terms, it basically just runs encoded PowerShell scripts with variations of the flag. This would mean that each would look different than the other but still yield the same output. Each run uses one variation, set with `-InputArgs`.

<img width="958" height="490" alt="image" src="https://github.com/user-attachments/assets/6e5d12a3-81da-4e72-a031-7047a113c3e4" />


## Prediction (written before running)
I think there will be maybe 5 events. I am not too sure exactly what will show or how the events will vary, as this is my first time using AtomicRedTeam. I do like the suprise though, as I won't know what an attacker will send my way at a job. I had watched a video before this where someone showed how an Encoded Powershell may look like in logs so I am expecting Image to show Powershell but not sure what Parent Image might be.

## What I ran

Prerequisite (needed internet, so egress was on briefly):
```powershell
Invoke-AtomicTest T1059.001 -TestNumbers 15 -GetPrereqs
```

Default run, then variations one at a time:
```powershell
Invoke-AtomicTest T1059.001 -TestNumbers 15
Invoke-AtomicTest T1059.001 -TestNumbers 15
Invoke-AtomicTest T1059.001 -TestNumbers 15 -InputArgs @{ encoded_command_param_variation = "EncodedCommand" }
Invoke-AtomicTest T1059.001 -TestNumbers 15 -InputArgs @{ command_line_switch_type = "ForwardSlash" }
Invoke-AtomicTest T1059.001 -TestNumbers 15 -InputArgs @{ command_line_switch_type = "EmDash" }
```
[Correct this list to what you really ran.]

| Time (Splunk display) | Variation | Executed | Detected |
|---|---|---|---|
| 19:45:52 | default (`-E`, hyphen) | Yes | Yes |
| 20:39:23 | default (`-E`, hyphen) | Yes | Yes |
| 21:47:48 | /E | Yes | Yes |
| 21:50:49 | -EncodedCommand | Yes | Yes |
| n/a | EmDash | Yes | N/A |

EmDash attempt: Not sure what happened. The test ran but it didn't show up anywhere.

## What happened
- **Test output:** All attempts other than the EmDash ran cleanly. I had no errors.
- **Sysmon EventCode 1:**
  - `Image`: `C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe`
  - `CommandLine`: `powershell.exe -NoProfile -E <base64>`
  - `ParentImage`: `C:\Windows\System32\wbem\WmiPrvSE.exe` (the harness starts the encoded command through WMI, not directly from my PowerShell window)
  - `User`: `LAB\Administrator`
  - Decoded base64 (UTF-16LE): Write-Host 14d41786-eb13-4c0a-b504-2d1df554c6fa
- **PowerShell 4104:** Not available in Splunk. The client logs 4104 script block events locally, but its PowerShell log is not reaching Splunk (see Notes). DC01's is.
- **Other events:**
  - A wrapper process per run: `"powershell.exe" & {Out-ATHPowerShellCommandLineParameter ... -EncodedCommandParamVariation <value> -Execute ...}`, parent PowerShell. This is the harness starting the test, not attacker behavior
  - Prerequisite-check processes (`Get-Module -Name AtomicTestHarnesses ...`) from `-CheckPrereqs`

## Detection Table result
The quality is a little bad because I had to generate many events to troubleshoot but after running the detection command these were my results.
<img width="2304" height="695" alt="Screenshot 2026-12-11 190720" src="https://github.com/user-attachments/assets/903f6ff6-d0a8-4e16-8819-806b466a66aa" />


## Decoded Base64
After the detecting the first encoded powershell log, I decoded it in base64 and (UTF-16LE). This was the result of that.

<br>

<img width="614" height="838" alt="Screenshot 2026-12-11 183134" src="https://github.com/user-attachments/assets/614af225-5a13-476a-b029-ed68f1273940" />

## Prediction vs result
- Well some of my predictions were kind of dumb, like of course it was going to be powershell.
- I also didn't realize that it just runs one variation per test, and I have to set the variation.
- I expected 5 events. I ended up manually running it 5 times but the EmDash didn't show, so I only ended up with 4 events shown.

## Detection result
- **Detection used:** [PowerShell encoded command](../detections/T1059.001-encoded-command.md)
- **Fired:** Yes, on all 4 variations that executed
- **Not tested:** the EmDash variation did not run, so Unicode-dash spellings are unverified
- **Normal activity check:** Normal activity like Get-Proccess did not match.

## Cleanup
- **Cleanup command run:** yes
- **Reverted to snapshot:** client-baseline-art-ready

## Notes
- Running scripts was blocked by the execution policy in a new PowerShell window. Fix: `Set-ExecutionPolicy Bypass -Scope Process` (or RemoteSigned for the current user)
- The test's prerequisite is a download from the PowerShell Gallery, so egress had to be turned on briefly
- Splunk searches over "Last 24 hours" returned nothing, while "All time" found the events. Event times were later than the Splunk server's "now" (time zone or clock mismatch)
- The client's PowerShell 4104 events are not reaching Splunk. Config is correct (`index = windows`, input enabled), and a forwarder restart did not fix it. Still open
