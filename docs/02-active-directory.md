# DC01: Domain Controller

**Status:** Built. AD, DNS and DHCP are running, and Sysmon and the Universal Forwarder send logs to Splunk.

## Overview
DC01 is the lab's Windows Server domain controller. It runs Active Directory, DNS, and DHCP for the `lab.internal` domain, so it holds the users and groups, answers name lookups, and hands out addresses to lab machines.

## Why it's needed
It gives the lab a realistic domain environment: authentication, users, and the Kerberos/LDAP traffic that attacks often target and detections watch. It also makes the lab self-contained. Clients get their address, gateway, and DNS from DC01, and they find the domain through it.

## Specs
| | |
|---|---|
| OS | Windows Server 2022 Standard (Desktop Experience), evaluation |
| CPU | 2 vCPU |
| RAM | 4 GB |
| Disk | 60 GB |
| IP | 172.16.10.10/24 (static) |
| Gateway | 172.16.10.1 (pfSense) |
| DNS | 172.16.10.10 (itself) |
| Adapter | `VMnet2` (host-only), the lab's only network |

## Setup

**Network.** I gave DC01 a static IP with pfSense as the gateway and its own address as DNS. AD relies on DNS to locate the domain controller, so a DC points at itself. 

**Domain.** I installed AD DS and DNS and promoted DC01 to a new forest for the domain `lab.internal`.

<img width="561" height="248" alt="image" src="https://github.com/user-attachments/assets/7ccc0281-d90e-4dad-b250-33456e0b5df8" /> 

---

**OUs, groups, and users.** I created three OUs (`LabUsers`, `LabComputers`, `LabGroups`), two groups (`IT`, `Finance`) in `LabGroups`, and four test users in `LabUsers`. I did this with a PowerShell script, [`scripts/New-LabUsers.ps1`](../scripts/New-LabUsers.ps1), that reads `users.csv` and creates one user per row, so it's repeatable and reviewable. The script prompts for the test-user password, so no password is stored in the repo. `LabComputers` is where the Windows client's computer account will go when it joins.

<img width="1008" height="566" alt="image" src="https://github.com/user-attachments/assets/67ef7ccf-d459-4542-8904-d533603e73dc" />

---

**DHCP.** I installed the DHCP role through PowerShell and created a scope of `172.16.10.100-200`, with router `172.16.10.1`, DNS `172.16.10.10`, and the domain name `lab.internal` as options. The range sits away from the static addresses (`.1`, `.10`, `.20`), so nothing collides. I authorized the server in AD (only approved servers can run DHCP) and completed the DHCP security group step.

<img width="877" height="174" alt="image" src="https://github.com/user-attachments/assets/4c1e1a18-6b1a-4b8f-b88c-e0864b11427b" />

**DNS forwarder.** DC01 answers for `lab.internal`. Everything else is forwarded to pfSense (`172.16.10.1`), so external names resolve through the firewall.

**Tests.**
- Ping to pfSense replies
- `nslookup lab.internal` returns `172.16.10.10`
- `nslookup microsoft.com` resolves through the forwarder
- The pfSense GUI loads from a browser inside the DC
- `dcdiag /q` reports only the `SystemLog` test (see Notes)

---

**Sysmon and Universal Forwarder.** DC01 runs Sysmon with the [sysmon-modular config](../configs/sysmon/README.md), and the forwarder sends the Security, Sysmon and PowerShell logs to Splunk (port 9997, index `windows`). The screenshot shows DC01's events arriving in Splunk.

<img width="1132" height="680" alt="image" src="https://github.com/user-attachments/assets/3706b741-2ca8-463f-8a03-c672c2629b42" />



## Notes

### Problems and lessons

- **PowerShell errors from typos.** The script failed several times for small reasons, and each error message named the cause:
  - "not recognized as the name of a cmdlet" meant a misspelled command (a missing hyphen; cmdlets are `Verb-Noun`).
  - "`-Path` is not recognized" meant a line continuation had broken. The backtick must be the last character on the line.
  - A path ending in `OU=LabUsers,` meant a variable was empty. Variables don't carry over to a new PowerShell session.
  - "Could not find file `users.csv`" meant the CSV wasn't in the current folder (`.\` means the current folder).
- **DHCP typos.** A misspelled cmdlet, a misspelled parameter (`-StarRange`), and a missing digit in an IP address (`17.16.10.100`) created a stray `17.16.10.0` scope. I removed it and recreated the scope correctly. Lesson: read the numbers in an error message, and use Tab completion for command names.
- **`dcdiag` `SystemLog` warnings.** After setting up DHCP, `dcdiag` flagged DHCP events: its security groups were missing because the post-install step wasn't finished, and a few startup events from DHCP and DNS coming up before AD was ready. I ran `Add-DhcpServerSecurityGroup`, restarted the DHCP service, and confirmed the groups and the authorization. The test reads recent log events, so old ones can linger after the cause is fixed. [Add the result of re-running `dcdiag` here.]

### What I'd do differently
- Write the script in the ISE script pane and run it with F5 instead of typing blocks in the console, so a typo is a one-line fix.
- Check every IP address in a command before pressing Enter.

### Snapshot
`dc01-ad-built`
