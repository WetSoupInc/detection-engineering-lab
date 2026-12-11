# Attack run: 2026-12-11, T1059.001 test 15

## Setup
- **Technique:** T1059.001, PowerShell
- **Atomic test:** 15, ATHPowerShellCommandLineParameter -EncodedCommand parameter variations
- **Host:** WIN-CLIENT
- **Snapshot before run:** `client-baseline-atomic-ready`
- **Egress toggle:** Off
- **Time started:** [4:45pm, ETC]

## What the test does
In simple terms, it basically just runs encrypted PowerShell scripts with variations of the flag. This would mean that each would look different than the other but still yield the same output. 

<img width="958" height="490" alt="image" src="https://github.com/user-attachments/assets/6e5d12a3-81da-4e72-a031-7047a113c3e4" />


## Prediction (written before running)
I think there will be maybe 5 events. I am not too sure exactly what will show or how the events will vary, as this is my first time using AtomicRedTeam. I do like the suprise though, as I won't know what an attacker will send my way at a job. I had watched a video before this where someone showed how an Encoded Powershell may look like in logs so I am expecting Image to show Powershell but not sure what Parent Image might be.

## What I ran
```powershell
Invoke-AtomicTest T1059.001 -TestNumbers 15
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
