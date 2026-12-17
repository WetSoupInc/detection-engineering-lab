# VM Setup Checklist and Troubleshooting Log

Build order: **VMware network → pfSense → DC01 → WIN-CLIENT → SPLUNK → tools**. A VM is only done when it passes its test. Snapshot after each pass, then flip its row in the README.

For every VM, tick both **Connected** and **Connect at power on** on each network adapter.

## Summary

| VM | OS (download) | vCPU / RAM / Disk | Firmware | VMware adapter(s) | IP |
|---|---|---|---|---|---|
| pfSense | pfSense CE, installed with the Netgate Installer ISO (online installer, needs internet through the WAN adapter; choose CE) | 1 / 1 GB / 16-20 GB | BIOS | NIC 1: NAT (`VMnet8`) = WAN; NIC 2: `VMnet2` = LAN | LAN `172.16.10.1/24` |
| DC01 | Windows Server 2022 Standard (Desktop Experience), 180-day evaluation ISO (Microsoft Evaluation Center) | 2 / 4 GB / 60 GB | BIOS or UEFI | `VMnet2` only | `172.16.10.10/24` static |
| WIN-CLIENT | Windows 11 Enterprise, evaluation ISO (Microsoft Evaluation Center) | 2 / 4 GB / 60 GB | UEFI + vTPM | `VMnet2` only | DHCP from DC (`172.16.10.100-200`) |
| SPLUNK | Ubuntu Server 24.04 LTS (x86-64 ISO), plus Splunk Enterprise for Linux (`.deb` or `.tgz`, free splunk.com account) | 4 / 8 GB / 80+ GB | BIOS | `VMnet2` only | `172.16.10.20/24` static |

Notes on the OS choices:
- **Windows 11 Enterprise eval** is the client because it is the current version and the eval ISO is reliably available. Windows 10 Enterprise evals have been inconsistent to find. If you'd rather avoid the TPM step, Windows 10 Enterprise LTSC 2021 evaluation is reportedly still available, but verify on the Evaluation Center first.
- **Ubuntu Server 24.04 LTS** is listed as a supported Splunk Enterprise platform. Don't use a newer Ubuntu release until Splunk's supported-OS page lists it.
- Evaluation copies expire (Server about 180 days, Windows client about 90). That's fine for a lab, but note the install dates in the build log.
- **Subnet:** the lab uses `172.16.10.0/24` instead of a `10.x` range to avoid overlap with campus and VPN networks.

Record your decisions here:
- AD domain name: ___lab.internal___________
- Lab admin accounts: stored in a password manager (BitWarden)
- ISO download dates: _____Varies_________

## 0. VMware network (once)

- [x] Virtual Network Editor: add `VMnet2`, **host-only**, subnet `172.16.10.0/24`, **DHCP off**
- [x] Host access: keep the host virtual adapter connected, with a static `172.16.10.2` (mask `255.255.255.0`, no gateway or DNS). VMware's host adapter may otherwise grab `.1`, which is pfSense's address
- [x] For every VM at creation: remove shared folders, disable clipboard and drag-and-drop
- [x] For every VM after the OS install: install VMware Tools 

## 1. pfSense (gateway and firewall)

- [x] New VM, guest OS type FreeBSD 14 64-bit, 1 vCPU, 1 GB RAM, 16-20 GB disk
- [x] Add a second network adapter. NIC 1 = NAT (WAN), NIC 2 = `VMnet2` (LAN)
- [x] Install pfSense CE with the Netgate Installer (UFS filesystem). When assigning interfaces, check the MAC addresses so WAN and LAN aren't swapped
- [x] LAN: `172.16.10.1/24`. **Turn LAN DHCP off** (the DC does DHCP)
- [x] WAN: untick "Block private networks" (VMware's NAT subnet is private)
- [x] Firewall: allow LAN-out at first. Later, replace it with a rule you toggle for updates only, and block outbound the rest of the time
- [x] **Test:** the pfSense web GUI loads from the host at `https://172.16.10.1`
- [x] **Test:** console option 7 (Ping host) to `8.8.8.8` replies, and Status → Interfaces shows a WAN address from VMware NAT
- [x] Snapshot: `pfsense-baseline`

## 2. DC01 (Windows Server 2022)

- [x] New VM, 2 vCPU, 4 GB RAM, 60 GB disk, adapter `VMnet2`
- [x] Isolation settings before first boot (shared folders off, drag-and-drop and copy-paste off)
- [x] Install Server 2022 Standard with Desktop Experience. Rename to `DC01`
- [x] Static IP `172.16.10.10/24`, gateway `172.16.10.1`, DNS `172.16.10.10` (itself)
- [x] Install AD DS + DNS, promote to a new forest, create OUs, groups, and test users (script this with PowerShell and a CSV)
- [x] Install DHCP: scope `172.16.10.100-200`, router option `172.16.10.1`, DNS option `172.16.10.10`, then authorize it
- [x] DNS forwarder: `172.16.10.1` (pfSense), so external names resolve
- [x] **Test:** ping `172.16.10.1`; `nslookup` your domain; resolve `microsoft.com` (only while egress is allowed); open `https://172.16.10.1` from a browser inside the DC
- [x] Snapshot: `dc01-ad-built`

## 3. WIN-CLIENT (Windows 11 Enterprise)

- [x] New VM, 2 vCPU, 4 GB RAM, 60 GB disk, UEFI firmware, adapter `VMnet2`
- [x] Isolation settings before first boot (shared folders off, drag-and-drop and copy-paste off)
- [x] Add a Trusted Platform Module device (Workstation requires encrypting the VM to enable this; store the encryption password in your password manager, not in the repo)
- [x] Install Windows 11 Enterprise. Rename to `WIN-CLIENT`
- [x] **Test before joining:** it received a `172.16.10.1xx` address, gateway `.1`, DNS `.10`. If not, fix DHCP on the DC first
- [x] Join the domain, log in as a domain user
- [x] If the join fails: check DNS first, then clock skew
- [x] Snapshot: `client-domain-joined`

## 4. SPLUNK (Ubuntu Server 24.04.5)

- [x] New VM, 4 vCPU, 8 GB RAM, 80+ GB disk, adapter `VMnet2`
- [x] Isolation settings before first boot (shared folders off, drag-and-drop and copy-paste off)
- [x] Install Ubuntu Server (minimal, with OpenSSH). Hostname `splunk`
- [x] Static IP `172.16.10.20/24` via netplan, gateway `172.16.10.1`, DNS `172.16.10.10`
- [x] Install `open-vm-tools`
- [x] Install Splunk Enterprise, enable boot-start, create the admin account
- [x] Enable receiving on port 9997 and create your index (for example `windows' or a lab index of your choice)
- [x] If you enable `ufw`, allow 9997 (forwarders), 8000 (web UI), and 22 (SSH)
- [x] **Test:** `ss -tlnp` shows 9997 and 8000 listening, and the web UI loads from the host or client
- [x] Snapshot: `splunk-installed`

## 5. Tools and verification

- [x] Install Sysmon on DC01 and WIN-CLIENT with your chosen config (record the source in `configs/` and the README)
- [x] Install the Universal Forwarder on both. `outputs.conf` points to `172.16.10.20:9997`, and `inputs.conf` collects Security, Sysmon, and PowerShell logs
- [x] **Verify:** `index=* | stats count by host, sourcetype` shows events from both hosts
- [x] Snapshot everything as a clean baseline
- [x] Install Atomic Red Team on the client last, after logs are flowing, and add the Defender exclusion for its test folder only (document it)

## Connectivity ladder

When something doesn't work, climb this in order. The first rung that fails is the problem.

0. Check the VM's network adapter settings (right VMnet, **Connected** ticked)
1. Ping the gateway (`172.16.10.1`)
2. Ping another VM
3. Resolve a DNS name (`nslookup`)
4. Reach the internet (only while egress is allowed)

## Troubleshooting notes

| Date | VM | Symptom | Root cause | Fix |
|---|---|---|---|---|
| 11-22-2026 | pfSense | Ping to the LAN address worked, but the web GUI timed out | LAN adapter was disconnected in the VM settings (Connect at power on unticked) | Reconnected the adapter. I also moved the lab to `172.16.10.0/24` while troubleshooting, to avoid overlap with campus `10.x` ranges |
| 12-03-2026 | DC01 | Running the user script: "not recognized as the name of a cmdlet" | Misspelled cmdlet name (missing hyphen), a typo in an OU name, and a missing `$` on a variable | Fixed the typos. Use Tab completion and read the name in the error text |
| 12-03-2026 | DC01 | `Import-Csv: Could not find file 'users.csv'` | The CSV didn't exist in the current folder (`.\` means the current folder) | Created `users.csv` in that folder and reran only the user block |
| 12-03-2026 | DC01 | `'-Path' is not recognized as a cmdlet` | The backtick line continuation wasn't the last character on the line, so `New-ADUser` ended early | Put the `New-ADUser` command on one line |
| 12-03-2026 | DC01 | `New-ADUser: The object name has bad syntax`, with a path ending `OU=LabUsers,` | `$base` was empty: variables don't carry over to a new PowerShell session | Set `$base` and `$pw` again, then reran the user block |
| 12-05-2026 | DC01 | `Add-DhcpServerv4Scope` errors, and a stray `17.16.10.0` scope | A misspelled cmdlet, a misspelled parameter (`-StarRange`), and a missing digit in the IP address | Removed the stray scope with `Remove-DhcpServerv4Scope`, then created the scope with the correct values |
| 12-05-2026 | DC01 | `dcdiag` failed `SystemLog` (DHCP events 040B/040C, 0423, DNS registration 168E) | DHCP post-install step not completed (security groups missing); some events were from services starting before AD was ready | Ran `Add-DhcpServerSecurityGroup` and restarted the DHCP service. Re-run `dcdiag` later, since the test reads recent log events |
| 12-05-2026 | WIN-CLIENT | Windows 11 setup kept returning to the start of the local account screen after the third security question ("Something went wrong") | Not confirmed. The account name was `Local`, and changing it fixed the loop, so the name is the likely cause | Used a different account name (`labadmin`) |
| 12-08-2026 | WIN-CLIENT | Security and PowerShell logs reached Splunk, but Sysmon logs didn't. `splunkd.log` showed `Could not subscribe to Windows Event Log channel 'Microsoft-Windows-Sysmon/Operational'`, `errorCode=5` | Access denied (error code 5). The forwarder service was running as the limited `NT SERVICE\SplunkForwarder` account, which most likely lacks read access to the Sysmon log. Not confirmed by checking the log's permissions | Changed the service to run as Local System (`sc.exe config SplunkForwarder obj= LocalSystem`), restarted it, and waited a few minutes. Sysmon events then arrived. Local System is a lab shortcut; production would use a least-privilege account with explicit channel access |
| 12-10-2026 | SPLUNK | After installing the Sysmon add-on, searches on the old sourcetype returned nothing and no Sysmon fields were extracted | The add-on relabeled the sourcetype to XmlWinEventLog, and its field extractions didn't apply to the XML events. Not fully confirmed | Searched by the new sourcetype and extracted fields with rex.
| 12-11-2026 | WIN-CLIENT | Importing the Invoke-AtomicRedTeam module in a new PowerShell window failed: "running scripts is disabled on this system" | The PowerShell execution policy blocks scripts. It is not Defender, and not the folder exclusion | `Set-ExecutionPolicy Bypass -Scope Process` (this window only), or `RemoteSigned -Scope CurrentUser` |
| 12-11-2026 | WIN-CLIENT | T1059.001 test 15 needed a prerequisite and wouldn't run | The test needs the AtomicTestHarnesses module, which comes from the PowerShell Gallery, and egress was off | Turned the egress toggle on, ran `-GetPrereqs`, turned it off again, and confirmed isolation was back |
| 12-11-2026 | SPLUNK | Search over "Last 24 hours" returned nothing, but "All time" showed the events | Events were stamped later than the Splunk server's current time. Probably the Splunk VM's clock or time zone is off by a few hours. Not confirmed or fixed | Search with `earliest=-1d latest=+1d`, or All time. Fixing the Splunk VM's clock is a later task |
| 12-11-2026 | WIN-CLIENT | PowerShell script block events (4104) were in the client's local log but not in Splunk, while DC01's arrived | Not found. The input stanza shows `disabled = 0` and `index = windows`, and a forwarder restart didn't help | This was fixed by changing Splunk to "All Time". The PowerShell detection uses Sysmon process events only |
| 12-12-2026 | WIN-CLIENT | Atomic test T1136.001-4 failed with exit code 2: "the password does not meet the password policy requirements" (error 2245) | The test's default password didn't meet the account password policy | I just ran it again and it was fine. |
| 12-17-2026 | WIN-CLIENT | `ipconfig` showed `169.254.x.x`, and `ipconfig /renew` timed out ("unable to contact your DHCP server") | Not found. The adapter was connected on `VMnet2`, DC01's DHCP service was running, the scope was active and the server was authorized, and the client could reach DC01 once given a static address | Set a static `172.16.10.150` with DNS `172.16.10.10` as a workaround. Next checks: DC01's DHCP binding (`Get-DhcpServerv4Binding`) and firewall, then switch the client back to DHCP |
| 12-17-2026 | WIN-CLIENT | `Invoke-RestMethod` to Splunk's API (port 8089) failed with a certificate trust error | Splunk's management port uses a self-signed certificate, and Windows PowerShell 5.1 has no simple switch to skip the check | Added a certificate policy that accepts any certificate, for the script's session only. A lab shortcut; production would use an internal CA or pin Splunk's certificate |
| 12-17-2026 | WIN-CLIENT | `Add-Type` failed with "Identifier expected" | A parameter in the embedded C# code had a type but no name (`WebRequest` with nothing after it) | Added the name (`WebRequest req`). The error pointed at the right line |
| 12-17-2026 | WIN-CLIENT | Running the saved script: "running scripts is disabled on this system" | The execution policy applies to saved `.ps1` files | `Set-ExecutionPolicy Bypass -Scope Process` before running |
| 12-17-2026 | WIN-CLIENT | Atomic test T1136.001-4 timed out after 120 seconds (exit code -1) | Passwords over 14 characters make `net user` ask a Y/N question (an old pre-Windows 2000 compatibility warning), and the script can't answer it | Used a shorter password (12 characters) that still meets the policy |
| 12-17-2026 | WIN-CLIENT | The script reported PASS even though the test failed on the password policy | Not a bug. The failed `net user /add` still created the account and deleted it 3 ms later (4720, then 4726), so the detection really fired | Fixed the test password. Updated the detection docs: a 4720 followed right away by a 4726 points to a failed attempt |
