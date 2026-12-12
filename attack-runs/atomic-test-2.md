# Attack run: 2026-12-12, T1136.001 test [n]

## Setup
- **Technique:** T1136.001, Create Account: Local Account
- **Atomic test:** 4, Create a new user in a command prompt
- **Host:** WIN-CLIENT
- **Snapshot before run:** client-baseline-art-ready
- **Egress toggle:** Off
- **Time started:** 3:47pm ETC

## What the test does
The test will create a user in the command prompt. This test is much more light than some of the other ones but it could be a reality in which a threat actor creates an account.

<img width="960" height="376" alt="image" src="https://github.com/user-attachments/assets/e420f94b-4cdf-4096-9026-e4638d8dcc5e" />


## Prediction (written before running)
Because I have already seen an atomic test due to the first one my guess will be a little more simple. I would simply assume that an account will be created with the command prompt as the image. I could see this showing up in security logs under event ID 4720. Not too sure what the parent image would be. If this was a real attempt maybe a macro than ran or some form of persistence but not sure for the test. After a little research before running this test, I would also look to check Sysmon events to see what process where running that could have created this new user. 


## What I ran

```powershell
[the exact commands you ran, copied from your PowerShell history]
```

| Time (Splunk display) | Test / variation | Executed | Detected |
|---|---|---|---|
| [time] | [test number and what was different] | [Yes/No] | [Yes/No] |

Errors or odd output: [paste any]

## What happened
- **Test output:** [Did it run cleanly? Any errors?]
- **Security event:**
  - `EventCode`: [ ]
  - New account name: [field and value]
  - Who created it: [field and value]
  - Other Security events around the same time: [ ]
- **Sysmon EventCode 1:**
  - `Image`: [ ]
  - `CommandLine`: [ ]
  - `ParentImage`: [ ]
  - `User`: [ ]
  - More than one process for one command? [Yes/No, what]
- **Other events:** [anything else near the same time]

Test output

<br>

<img width="956" height="135" alt="image" src="https://github.com/user-attachments/assets/bff63e65-f546-4c7d-bcf5-9e0137916990" />

---

Security Event

<br>

<img width="1128" height="553" alt="image" src="https://github.com/user-attachments/assets/f0091033-715e-4859-b1cb-30108d001954" />

---
Sysmon Event

<br>

<img width="851" height="1059" alt="image" src="https://github.com/user-attachments/assets/0a8fd96a-be69-4629-bb89-0bce3cd52b7b" />


## Prediction vs result
[Your words: what you expected, what you got, what surprised you, what you got wrong.]

## Detection result
- **Detection used:** [link, for example `../detections/T1136.001-[short-name].md`]
- **Fired:** [Yes/No, and on which events]
- **Not tested:** [anything you did not try]
- **Normal activity check:** [What normal activity you did, and whether the detection stayed quiet]

![Detection results](images/[screenshot-name].png)

## Cleanup
- **Cleanup command run:** [yes/no]
- **Test account removed:** [yes/no, how you checked]
- **Reverted to snapshot:** [yes/no, which one]

## Notes
- [Problems, fixes, things you didn't understand, what you'd change next time]
