# Attack run: 2026-12-10, T1059.001 test [n]

## Setup
- **Technique:** T1059.001, PowerShell
- **Atomic test:** [n], [test name]
- **Host:** WIN-CLIENT
- **Snapshot before run:** `client-baseline-atomic-ready`
- **Egress toggle:** Off
- **Time started:** [time, with time zone]

## What the test does
[What the atomic actually runs, in your own words, from `-ShowDetails`.]

## Prediction (written before running)
[Which events you expected, and which fields you expected to show it.]

## What I ran
```powershell
Invoke-AtomicTest T1059.001 -TestNumbers [n]
```

## What happened
- **Test output:** [Did it run cleanly? Any errors?]
- **Sysmon EventCode 1:** [what you found: Image, ParentImage, CommandLine, User]
- **PowerShell 4104:** [what you found]
- **Other events:** [anything unexpected]

![Events in Splunk](images/[screenshot-name].png)

## Prediction vs result
[What matched, what didn't, what surprised you.]

## Detection result
- **Detection used:** [link to the detection file]
- **Fired:** [Yes / No]
- **Normal activity check:** [Did it stay quiet on normal PowerShell?]

## Cleanup
- **Cleanup command run:** [yes/no]
- **Reverted to snapshot:** [yes/no]

## Notes
[Problems, lessons, what to change next time.]
