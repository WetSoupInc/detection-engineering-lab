# Attack run: 2026-12-12, T1136.001 tests 4 and 5

## Setup
- **Technique:** T1136.001, Create Account: Local Account
- **Atomic test:** 4, Create a new user in a command prompt. Then test 5, Create a new user in PowerShell.
- **Host:** WIN-CLIENT
- **Snapshot before run:** client-baseline-art-ready
- **Egress toggle:** Off
- **Time started:** 2026-12-12 23:47 UTC (the VM clock showed 3:47 PM and Splunk displayed 6:47 PM, so the VM clock is not on Eastern time)

## What the test does
The test will create a user in the command prompt. This test is much more light than some of the other ones but it could be a reality in which a threat actor creates an account.

<img width="960" height="376" alt="image" src="https://github.com/user-attachments/assets/e420f94b-4cdf-4096-9026-e4638d8dcc5e" />


## Prediction (written before running)
Test 4: Because I have already seen an atomic test due to the first one my guess will be a little more simple. I would simply assume that an account will be created with the command prompt as the image. I could see this showing up in security logs under event ID 4720. Not too sure what the parent image would be. If this was a real attempt maybe a macro than ran or some form of persistence but not sure for the test. After a little research before running this test, I would also look to check Sysmon events to see what process where running that could have created this new user. 

<br>

Test 5: Likely similar to test 4 but with PowerShell. I would add more but honestly I think that's it.

## What I ran

```powershell
Invoke-AtomicTest T1136.001 -TestNumbers 4
Invoke-AtomicTest T1136.001 -TestNumbers 5
```


| Time (Splunk display) | Test / variation | Executed | Detected |
|---|---|---|---|
| 18:47:19 | test 4, first attempt | Failed (exit code 2) | No |
| 18:47:41 | test 4, second attempt | Yes | Yes (4720 and Sysmon) |
| 19:57:22 | test 5, PowerShell | Yes | 4720: Yes. Sysmon `net user /add` search: No |

Errors or odd output:
- First attempt of test 4 failed with exit code 2: "The password does not meet the password policy requirements" (NET HELPMSG 2245)

## What happened
- **Test output:**
  - First attempt: failed on the password policy (exit code 2), so no account was created
  - Second attempt: Clean, no errors
- **Security event (4720):**
  - `EventCode`: 4720
  - New account name: `New_Account_Account_Name` = `T1136.001_CMD`
  - Who created it: `Administrator` (the first value in `Account_Name`, which holds both the creator and the new account)
  - Other Security events around the same time: None
  - Test 5: the same event fired for `T1136.001_PowerShell`, created by `Administrator`
- **Sysmon EventCode 1 (test 4):** two events for one command
  - `net.exe`:
    - `Image`: `C:\Windows\System32\net.exe`
    - `CommandLine`: `net user /add "T1136.001_CMD" "<password>"` (the real command line has the password in plain text)
    - `ParentImage`: `C:\Windows\System32\cmd.exe`, started with `"cmd.exe" /c net user /add ...`
    - `User`: `LAB\Administrator`, `IntegrityLevel` High
  - `net1.exe`:
    - `Image`: `C:\Windows\System32\net1.exe`
    - `CommandLine`: `C:\WINDOWS\system32\net1 user /add ...`
    - `ParentImage`: `C:\Windows\System32\net.exe`
  - More than one process for one command? Yes. `net.exe` hands the work to `net1.exe`. The `ParentProcessGuid` of `net1.exe` matches the `ProcessGuid` of `net.exe`
  - What started `cmd.exe`: Not sure.
  - `RuleName` on both events is `technique_id=T1018, Remote System Discovery`. This is a generic tag the Sysmon config puts on `net` commands, not an account-creation label
- **Sysmon EventCode 1 (test 5):** net.exe ran, the detection had to be altered so that it included Powershell. 
- **Other events:** the earlier 4720 events in the same search (12-05) are Windows setup accounts, not tests (see Notes)

Test output

<br>

<img width="956" height="135" alt="image" src="https://github.com/user-attachments/assets/bff63e65-f546-4c7d-bcf5-9e0137916990" />
<img width="630" height="153" alt="image" src="https://github.com/user-attachments/assets/d826309d-4f14-4878-980a-ecbf14708221" />

---

Security Event

<br>

<img width="1095" height="929" alt="image" src="https://github.com/user-attachments/assets/0be41b7e-cb1d-44dc-91cb-5b54e5c12eb7" />


---
Sysmon Event

<br>

<img width="851" height="1059" alt="image" src="https://github.com/user-attachments/assets/0a8fd96a-be69-4629-bb89-0bce3cd52b7b" />


## Prediction vs result
[Your words. Facts to draw on:
- Predicted an account created, with the command prompt as the image. The account was created, but `cmd.exe` was the parent. The images were `net.exe` and then `net1.exe`
- Predicted event ID 4720 in the Security log. Correct
- Didn't know the parent. It was `cmd.exe` (and `net.exe` for `net1.exe`)
- Predicted checking Sysmon to find the process that created the account. Correct, and it worked
- Surprises: two process events for one command, the password visible in the command line, and the first attempt failing on password policy]

## Detection result
-- **Detection used:**
  - [Sysmon: net user /add](../detections/T1136.001-net-user-add.md)
  - [Security: account created (4720)](../detections/T1136.001-local-account-created.md)
- **Fired:**
  - Security 4720 search: Yes, on test 4 and test 5
  - Sysmon `net user /add` search: Yes on test 4 (`net.exe` and `net1.exe`). Test 5: No
- **Not tested:** [for example creating an account from the GUI, adding to the Administrators group (tests 8 and 9), running `net1.exe` directly]
- **Normal activity check:** I used 'net user' and 'net view' to check and the detection stayed quiet.

---

Results for Security Events

<img width="1144" height="569" alt="image" src="https://github.com/user-attachments/assets/3a0fbe3d-b045-430d-bba8-51ad14291cf2" />

Results for Sysmon Events:

<img width="1141" height="482" alt="image" src="https://github.com/user-attachments/assets/846ecc48-5560-443d-bbc2-4670a4b8a85d" />


## Cleanup
- **Cleanup command run:** Yes, after test 5.
- **Test accounts removed:** Yes, went back to a snapshot and used 'Get-LocalUser'.
- **Reverted to snapshot:** Yes, client-baseline-art-ready.

## Notes
- The first attempt failed on the password policy. If I remember correctly, I just ran it again.
- The Sysmon command line contains the password in plain text. Real attackers' passwords would be captured too, and this is worth a line in the detection doc
- `Account_Name` in the 4720 event holds two values: the creator first, then the new account. `New_Account_Account_Name` is the new account only
- The earlier 4720 events in Splunk (12-05) are Windows setup accounts (`labadmin`, `defaultuser0`, `WDAGUtilityAccount`), created by machine accounts ending in `$`. They are normal background and good examples for the false positives section
- Time: the VM clock is about 8 hours behind UTC and Splunk displays Eastern. Use the UTC time from the Sysmon event to avoid confusion
