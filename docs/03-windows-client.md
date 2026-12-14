# WIN-CLIENT: Attack Target

**Status:** Built and domain-joined. Sysmon and the Universal Forwarder send logs to Splunk, and Atomic Red Team is installed. Atomic tests have been run here (see [attack-runs](../attack-runs/)).

## Overview
WIN-CLIENT is a domain-joined Windows 11 machine that acts as an employee workstation. It's where Atomic Red Team tests will run.

## Why it's needed
It plays the role of a user workstation, the most common starting point for real attacks, and it will produce the endpoint logs the detections are built on. Being domain-joined also means attacks can touch real AD behavior, like Kerberos logins and domain accounts.

## Specs
| | |
|---|---|
| OS | Windows 11 Enterprise (evaluation) |
| CPU | 2 vCPU |
| RAM | 4 GB |
| Disk | 60 GB |
| Firmware | UEFI, with a virtual TPM (the VM is encrypted to enable it) |
| IP | DHCP from DC01 (scope `172.16.10.100-200`) |
| Gateway / DNS | `172.16.10.1` (pfSense) / `172.16.10.10` (DC01) |
| Adapter | `VMnet2` (host-only), the lab's only network |
| Domain | `lab.internal`, computer account in the `LabComputers` OU |

## Setup

**VM and isolation.** I built the VM with UEFI and a virtual TPM, which Windows 11 requires. Shared folders, drag-and-drop, and copy-paste are disabled, since this is the machine that will run attack simulations.

**Windows install.** I installed Windows 11 Enterprise and created a local admin account (`labadmin`) during setup. The password is in my password manager.

**Network check before joining.** I confirmed the client got its settings from DC01: an address in `172.16.10.100-200`, gateway `172.16.10.1`, DNS `172.16.10.10`, and a DHCP server of `172.16.10.10`. That proves DHCP on the domain controller is working.

<img width="831" height="580" alt="image" src="https://github.com/user-attachments/assets/dc289d1a-fb7a-4b04-8283-f6691a43179d" />

---

**Domain join.** I joined the client to `lab.internal` with PowerShell (`Add-Computer`), which also renamed it to `WIN-CLIENT` and placed its computer account in the `LabComputers` OU. After the restart I logged in as a domain user to confirm the join, and checked from the DC that the computer account was in the right OU.

<img width="806" height="312" alt="image" src="https://github.com/user-attachments/assets/b4bdabaf-77b3-4047-9c5f-03556178a9ca" />

---

Sysmon is downloaded and running.

<img width="796" height="351" alt="Screenshot 2026-12-07 165215" src="https://github.com/user-attachments/assets/98ec3204-a7d2-4a9f-91f3-1bf05200d633" />


## Notes

### Snapshots
- `client-domain-joined`
- `win11-fresh-install`
- `client-baseline-art-ready`

### Defender exclusions
- `C:\AtomicRedTeam` (folder only), added when I installed Atomic Red Team. Its test files include tools Defender flags and deletes, so without the exclusion the tests can't exist. Defender still protects the rest of the client.

### Problems
- **Windows 11 setup loop.** During first setup, creating the local account kept sending me back to the start after the third security question ("Something went wrong"). I had named the account `Local`. Using a different name, `labadmin`, fixed it. I don't know for certain why `Local` failed, so I treat the name as the likely cause rather than a confirmed one.
- **Isolation and the network adapter.** After the pfSense problem earlier, I checked that the adapter was set to **Connected** and **Connect at power on** before testing the network.

### What I'd do differently
- Pick a descriptive local account name from the start, and keep a separate password manager entry for each lab account.
