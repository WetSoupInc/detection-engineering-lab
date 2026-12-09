# Detection Engineering Lab

An isolated Active Directory lab where I generate adversary behavior with Atomic Red Team, detect it in Splunk, and map the activity to MITRE ATT&CK.

**Status:** In progress | **Last updated:** 2026-12-09

## Overview

This project simulates a small company network so I can practice detection engineering. It has a domain controller running Active Directory (the users and logins), a Windows client that acts as an employee's workstation, a Splunk server on Ubuntu where logs are collected and searched, and a pfSense firewall that sits between the lab and the outside. The firewall blocks the lab from reaching my home network or any other private network, and only lets it reach the internet when I turn that on for updates (see [Safety and isolation](#safety-and-isolation)).

The goal is to test detections by running them against real attack behavior. I run Atomic Red Team on the client, a library of small, safe attack simulations, like running a suspicious PowerShell command. Sysmon records what the attack did, the logs are forwarded to Splunk, and I write a search that catches that behavior. That search is the detection, and I map each one to MITRE ATT&CK. PowerShell will tie it together: a script runs the simulation, checks whether the detection fired, and reports pass or fail.

The question this project answers: how do you know your detections work? You test them by running a safe version of the attack and checking whether the alert fires.

The lab environment is built. The detection work is next, so see [Progress](#progress) for what's done so far.

## Where to look

- **New here?** Read this page top to bottom, then the [Progress](#progress) table.
- **Want to see how a machine was built?** The [Documentation](#documentation) section links to one page per VM.
- **Want to see the configs?** They're in [`configs/`](configs/), and the Sysmon config has its own [README](configs/sysmon/README.md) explaining why I chose it.
- **Want to see what broke?** The troubleshooting log is in [`docs/vm-setup.md`](docs/vm-setup.md).

## Tools

PowerShell, Active Directory, Atomic Red Team, Sysmon, Splunk (Enterprise and Universal Forwarder), pfSense, VMware Workstation, MITRE ATT&CK

## How it works

1. **Attack:** Atomic Red Team runs a technique on the Windows client *(installed, no tests run yet)*
2. **Log:** Sysmon and Windows event logs record what happened *(working)*
3. **Ship:** The Splunk Universal Forwarder sends the logs to Splunk, port 9997 *(working)*
4. **Detect:** A Splunk search (the detection) looks for the behavior, mapped to MITRE ATT&CK *(planned)*
5. **Validate:** A PowerShell script runs the test, queries Splunk, and reports whether the detection fired *(planned)*

## Goals

- Build a repeatable lab: attack, log, detect, validate
- Write detections mapped to MITRE ATT&CK, each with the SPL and the test that proves it fires
- Automate the test-and-check loop with PowerShell
- Document what broke and why, so the lab is reproducible

## Architecture

```mermaid
flowchart LR
  NET((Internet)) -.->|egress toggle, off by default| GW
  subgraph Lab["Isolated lab network 172.16.10.0/24"]
    GW["pfSense<br/>172.16.10.1"]
    DC["DC01<br/>172.16.10.10<br/>AD, DNS, DHCP<br/>Sysmon, UF"]
    CL["WIN-CLIENT<br/>DHCP<br/>Sysmon, UF<br/>Atomic Red Team"]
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
| pfSense | pfSense CE | 1 / 1 GB | 172.16.10.1 (LAN) | Gateway; blocks private ranges; egress toggle | Built |
| DC01 | Windows Server 2022 | 2 / 4 GB | 172.16.10.10 (static) | AD DS, DNS, DHCP; Sysmon and forwarder | Built |
| WIN-CLIENT | Windows 11 Enterprise (evaluation) | 2 / 4 GB | DHCP from DC01 | Domain-joined target; Sysmon and forwarder; Atomic Red Team | Built |
| SPLUNK | Ubuntu Server 24.04 LTS | 4 / 8 GB | 172.16.10.20 (static) | Splunk Enterprise, receiving on 9997, index `windows` | Built |

**Host:** Desktop, VMware Workstation, 32 GB RAM

## Design decisions

- **Why VMware Workstation:** It's the hypervisor I already use and know well for hosting my VMs.
- **Why isolate the lab:** I want all malware-like behavior kept off my home LAN and from affecting anything outside the lab VMs. The controls are listed under [Safety and isolation](#safety-and-isolation).
- **Why `172.16.10.0/24`:** `10.x` addresses are common on campus networks and VPNs, so I chose a range that's unlikely to overlap with either.
- **Why pfSense:** It adds another layer to the environment and gives me controlled egress. I can allow updates when I need them and block what leaves the lab the rest of the time.
- **Why the firewall rules sit on the LAN interface:** Traffic from the lab enters pfSense on LAN, so that's where outbound connections are first checked. The private-range block sits above the egress toggle, so it applies even when internet access is on.
- **Why Ubuntu Server for Splunk:** Splunk Enterprise supports Ubuntu 24.04 on x86-64, it's an LTS release with long support, and having no desktop leaves more of the VM's RAM for Splunk.
- **Why Sysmon with Olaf Hartong's `sysmon-modular` config:** It provides telemetry aligned with MITRE ATT&CK techniques, which supports detection engineering better than a more generic deployment. The tradeoff is more noise and more data volume. Details are in the [Sysmon README](configs/sysmon/README.md).
- **Why Windows Security and PowerShell logs too:** Sysmon doesn't cover everything. The forwarders also collect the Windows Security log and the PowerShell Operational log, which many PowerShell-based techniques show up in.
- **Why a Defender exclusion on one folder only:** Atomic Red Team's test files include tools Defender flags and deletes. Excluding only `C:\AtomicRedTeam` lets the tests exist while Defender still protects the rest of the client.
- **Why PowerShell:** Atomic Red Team's runner is PowerShell and Splunk exposes a REST API, so one script can run a test, query Splunk, and report pass or fail. (Planned; see Progress.)

## Safety and isolation

| Control | Status |
|---|---|
| No bridged adapters; lab VMs sit on host-only `VMnet2`, and only pfSense's WAN uses NAT (`VMnet8`) | Done |
| All outbound traffic goes through pfSense | Done |
| Block lab access to private ranges (`RFC1918`), including the network my desktop is on | Done, tested 2026-12-09 |
| Internet access only through an egress toggle rule, off by default | Done, tested 2026-12-09 |
| Default "allow LAN to any" rules (IPv4 and IPv6) disabled | Done |
| Shared folders, clipboard, and drag-and-drop disabled | Applied per VM at creation (pfSense: to confirm) |
| Clean-baseline snapshots before any attack | Done |
| Defender exclusion limited to the lab client's test folder (`C:\AtomicRedTeam`) | Done |

My desktop reaches the lab through the VMware host adapter on `VMnet2` (`172.16.10.2`, static), which I use for the pfSense and Splunk web interfaces. It's the one deliberate way into the lab.

### Isolation test results (2026-12-09, from WIN-CLIENT)

| Test | Egress toggle off | Egress toggle on |
|---|---|---|
| Ping my desktop's network gateway (private range) | Blocked | Blocked |
| TCP port 80 to that gateway | Blocked | Not tested |
| Ping `8.8.8.8` (internet) | Blocked | Works |
| Ping DC01 and SPLUNK (lab) | Works | Works |
| Logs still reaching Splunk | Yes | Yes |
| pfSense and Splunk web UIs from my desktop | Work | Work |

Blocked attempts appear in the pfSense firewall log.

### Known limitations

- Splunk's web interface (HTTP) and the forwarder traffic on port 9997 are unencrypted. That's acceptable on a lab network, but a production deployment would use TLS.
- The Universal Forwarders run as Local System so they can read the Sysmon log. A production deployment would use a least-privilege account with explicit access to specific logs.
- Lab VMs talk to each other directly on `VMnet2`, so pfSense doesn't filter traffic between them. That's intended here, since the attack techniques run against lab machines.

## Progress

| Milestone | Status |
|---|---|
| Virtual network and pfSense | Done |
| DC01 (AD, DNS, DHCP) | Done |
| Client domain-joined | Done |
| Splunk server built | Done |
| Sysmon and Universal Forwarder on both Windows hosts, logs searchable in Splunk | Done |
| pfSense isolation rules built and tested | Done |
| Atomic Red Team installed on the client | Done |
| Clean-baseline snapshots | Done |
| First detection validated against an Atomic test | Next |
| PowerShell automation of the test-and-check loop | Planned |

## Documentation

- [Network design](docs/network-diagram.md)
- [VM setup checklist and troubleshooting log](docs/vm-setup.md)
- [pfSense](docs/01-pfsense.md)
- [DC01: Active Directory](docs/02-active-directory.md)
- [WIN-CLIENT: Windows 11](docs/03-windows-client.md)
- [SPLUNK](docs/04-ubuntu.md)
- [Sysmon configuration](configs/sysmon/README.md)

Detections and run results will be added to `detections/` and `attack-runs/` as they are written.

## Repository layout

```
.
├── README.md
├── docs/           # network design, one page per VM, screenshots (docs/images/)
├── configs/        # Sysmon config (with README), inputs.conf, outputs.conf
├── detections/     # one file per detection
├── scripts/        # PowerShell automation
└── attack-runs/    # results of each Atomic test run
```

## References

- [MITRE ATT&CK](https://attack.mitre.org/)
- [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team)
- [Invoke-AtomicRedTeam](https://github.com/redcanaryco/invoke-atomicredteam)
- [Sysmon (Microsoft Sysinternals)](https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon)
- [sysmon-modular by Olaf Hartong](https://github.com/olafhartong/sysmon-modular) (MIT license)
- [Splunk documentation](https://docs.splunk.com/)
- [pfSense documentation](https://docs.netgate.com/pfsense/en/latest/)
