# Detection Engineering Lab

An isolated Active Directory lab where I generate adversary behavior with Atomic Red Team, detect it in Splunk, and map the activity to MITRE ATT&CK.

**Status:** In progress | **Last updated:** 2026-12-06

## Overview

This project simulates a small company network so I can practice detection engineering. It has a domain controller running Active Directory (the users and logins), a Windows client that acts as an employee's workstation, a Splunk server on Ubuntu where logs are collected and searched, and a pfSense firewall that sits between the lab and the internet. Isolating the lab from my home network is in progress (see [Safety and isolation](#safety-and-isolation)).

The goal is to test detections by running them against real attack behavior. I run Atomic Red Team on the client, a library of small, safe attack simulations, like running a suspicious PowerShell command. Sysmon records what the attack did, the logs are forwarded to Splunk, and I write a search that catches that behavior. That search is the detection, and I map each one to MITRE ATT&CK. PowerShell will tie it together: a script runs the simulation, checks whether the detection fired, and reports pass or fail.

The lab is under construction, so see [Progress](#progress) for what's built so far.

## Tools

PowerShell, Active Directory, Atomic Red Team, Sysmon, Splunk (Enterprise and Universal Forwarder), pfSense, VMware Workstation, MITRE ATT&CK

### How it works

1. **Attack:** Atomic Red Team runs a technique on the Windows client
2. **Log:** Sysmon and Windows event logs record what happened
3. **Ship:** The Splunk Universal Forwarder sends the logs to Splunk (port 9997)
4. **Detect:** A Splunk search (the detection) looks for the behavior, mapped to MITRE ATT&CK
5. **Validate:** A PowerShell script runs the test, queries Splunk, and reports whether the detection fired

## Goals

- Build a repeatable lab: attack, log, detect, validate
- Write detections mapped to MITRE ATT&CK, each with the SPL and the test that proves it fires
- Automate the test-and-check loop with PowerShell
- Document what broke and why, so the lab is reproducible

## Architecture

```mermaid
flowchart LR
  NET((Internet)) -.->|controlled egress| GW
  subgraph Lab["Isolated lab network 172.16.10.0/24"]
    GW["pfSense<br/>172.16.10.1"]
    DC["DC01<br/>172.16.10.10<br/>AD, DNS, DHCP, Sysmon, UF"]
    CL["WIN-CLIENT<br/>DHCP<br/>Sysmon, UF, Atomic Red Team"]
    SP["SPLUNK<br/>172.16.10.20<br/>Ubuntu"]
    GW --- DC
    GW --- CL
    GW --- SP
    CL <-->|DNS, Kerberos, LDAP| DC
    DC -->|9997| SP
    CL -->|9997| SP
  end
```

### Components

| VM | OS | vCPU / RAM | IP | Role | Status |
|---|---|---|---|---|---|
| pfSense | pfSense CE | 1 / 1 GB | 172.16.10.1 (LAN) | Gateway, controlled egress | Built |
| DC01 | Windows Server 2022 | 2 / 4 GB | 172.16.10.10 (static) | AD DS, DNS, DHCP | Built |
| WIN-CLIENT | Windows 11 Enterprise (evaluation) | 2 / 4 GB | DHCP from DC01 | Domain-joined target, Atomic Red Team | Built |
| SPLUNK | Ubuntu Server 24.04 LTS | 4 / 8 GB | 172.16.10.20 (static) | Splunk Enterprise | Built |

**Host:** Desktop, VMware Workstation, 32 GB RAM

## Design decisions

- **Why VMware Workstation:** It's the hypervisor I already use and know well for hosting my VMs.
- **Why an isolated network:** I want all malware-like behavior kept off my home LAN and from affecting anything outside the lab VMs.
- **Why `172.16.10.0/24`:** `10.x` addresses are common on campus networks and VPNs, so I chose a range that's unlikely to overlap with either.
- **Why pfSense:** It adds another layer to the environment and gives me controlled egress. I can allow updates when I need them and limit what leaves the lab the rest of the time.
- **Why PowerShell:** Atomic Red Team's runner is PowerShell and Splunk exposes a REST API, so one script can run a test, query Splunk, and report pass or fail. (Planned; see Progress.)
- **Why Sysmon + Windows Security logs:** Planned. I'll document the config I choose and why.

## Safety and isolation

| Control | Status |
|---|---|
| No bridged adapters; lab runs on host-only `VMnet2` | Done |
| All outbound traffic goes through pfSense | Done |
| Egress limited to updates only (toggle rule on pfSense) | Planned |
| Shared folders, clipboard, and drag-and-drop disabled | Applied per VM at creation (pfSense: to confirm) |
| Clean-baseline snapshots before any attack | Planned (pfSense baseline taken) |
| Defender exclusion limited to the lab client's test folder | Planned |

My desktop reaches the lab through the VMware host adapter on `VMnet2` (`172.16.10.2`, static), which I use for the pfSense and Splunk web interfaces. It's the one deliberate way into the lab.

## Progress

| Milestone | Status |
|---|---|
| Virtual network and pfSense | Done |
| DC01 (AD, DNS, DHCP) | Done |
| Client domain-joined | Done |
| Splunk receiving logs from both Windows hosts | Done |
| First detection validated against an Atomic test | Planned |
| PowerShell automation of the test-and-check loop | Planned |

## Documentation

- [Network design](docs/network-diagram.md)
- [VM setup checklist](docs/vm-setup.md)
- [pfSense notes](docs/01-pfsense.md)

Detections, run results, and the troubleshooting log are added to `detections/`, `attack-runs/`, and `docs/` as they are written.

## Repository layout

```
.
├── README.md
├── docs/           # network diagram, screenshots, build notes
├── configs/        # Sysmon config, inputs.conf, etc.
├── detections/     # one file per detection
├── scripts/        # PowerShell automation
└── attack-runs/    # results of each Atomic test run
```

## References

- MITRE ATT&CK
- Atomic Red Team documentation
- Splunk documentation
