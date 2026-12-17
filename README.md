# Detection Engineering Lab

An isolated Active Directory lab where I run attack simulations with Atomic Red Team, catch them with Splunk searches, map each detection to MITRE ATT&CK, and check them with a PowerShell script.

**Status:** Core complete | **Last updated:** 2026-12-17

## What this is

I'm a cybersecurity student aiming for a SOC analyst role, and I built this to learn two things by doing them: sysadmin work (VMware, Active Directory, Linux servers, firewalls) and detection engineering (turning attacker behavior into a search that catches it).

The lab simulates a small company network: a domain controller, a Windows workstation, a Splunk server, and a pfSense firewall keeping everything off my home network. I run a safe simulation of an attack on the workstation, find it in the logs, write a search that catches it, then test that search against normal activity to see whether it stays quiet.

The question I'm answering: **how do you know your detections actually work?** You run a safe version of the attack and check.

## Results so far

| Technique | Detection | Data source | Atomic test | Result |
|---|---|---|---|---|
| T1059.001 PowerShell | [Encoded command](detections/T1059.001-encoded-command.md) | Sysmon process create | Test 15 | Fired on all 4 variations that ran |
| T1136.001 Create local account | [`net user /add`](detections/T1136.001-net-user-add.md) | Sysmon process create | Tests 4, 5 | Fired on test 4. Missed test 5 (PowerShell), a known blind spot |
| T1136.001 Create local account | [Account created (4720)](detections/T1136.001-local-account-created.md) | Windows Security log | Tests 4, 5 | Fired on both. Also checked automatically by the [validation script](scripts/README.md): PASS |

Each detection file has the search, what it misses, what could set it off by accident, and what an analyst would check first. The run records are in [`attack-runs/`](attack-runs/): [T1059.001](attack-runs/atomic-test-1.md) and [T1136.001](attack-runs/atomic-test-2.md). Each one has my prediction written *before* I ran the test, so you can see what I got right and wrong.

**Something the script caught:** on one run the test failed (its password didn't meet the policy), yet the script still reported PASS. Digging in, I found that a failed `net user /add` briefly creates the account and deletes it 3 ms later (event 4720, then 4726). So the detection really did fire, and my own doc's claim that "a failed attempt never produces a 4720" was wrong. I corrected it.

Example: the account-creation detection firing on the Atomic test, in Splunk.

<img width="1144" height="569" alt="Splunk search for Windows event 4720 showing the test accounts" src="https://github.com/user-attachments/assets/3a0fbe3d-b045-430d-bba8-51ad14291cf2" />

## How it works

1. **Attack:** Atomic Red Team runs a technique on the Windows client
2. **Log:** Sysmon and the Windows Security log record what happened
3. **Ship:** The Splunk Universal Forwarder sends the logs to Splunk
4. **Detect:** A Splunk search looks for the behavior, mapped to ATT&CK
5. **Validate:** I check the search fires on the test and stays quiet on normal activity. For the account-creation detection, a [PowerShell script](scripts/README.md) does this automatically: it runs the test, asks Splunk through its API whether the detection fired, and reports PASS or FAIL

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
    CL -->|8089 API, validation script| SP
  end
```

| VM | OS | IP | Role |
|---|---|---|---|
| pfSense | pfSense CE | 172.16.10.1 | Gateway, blocks private ranges, egress toggle |
| DC01 | Windows Server 2022 | 172.16.10.10 | Active Directory, DNS, DHCP, Sysmon, forwarder |
| WIN-CLIENT | Windows 11 Enterprise (eval) | DHCP (temporarily static, see limitations) | Domain-joined target, Sysmon, forwarder, Atomic Red Team, validation script |
| SPLUNK | Ubuntu Server 24.04 LTS | 172.16.10.20 | Splunk Enterprise, index `windows` |

Host: desktop with VMware Workstation, 32 GB RAM. Tools: PowerShell, Active Directory, Atomic Red Team, Sysmon, Splunk, pfSense, VMware, MITRE ATT&CK.

## Safety and isolation

Attack simulations run here, so keeping them contained was the first thing I built.

- Lab VMs sit on a host-only network with no bridged adapters. Only pfSense's WAN uses NAT.
- pfSense blocks every private range (`RFC1918`), including the network my desktop is on. Internet access only comes from an egress toggle rule that is **off by default**.
- I tested this on 2026-12-09 with the toggle off and on: private networks stayed unreachable both times, and lab traffic and logging kept working. Rules and results are in the [network design doc](docs/network-diagram.md#firewall-rules).
- Clean snapshots before any attack, and the Defender exclusion covers one folder only (`C:\AtomicRedTeam`).

## Known limitations

- Splunk's web interface and forwarder traffic (port 9997) are unencrypted. Fine for a lab, but production would use TLS.
- The validation script turns off certificate checking for its own session, because Splunk's API uses a self-signed certificate. Production would use a certificate from an internal CA, or pin Splunk's certificate.
- The forwarders run as Local System so they can read the Sysmon log. Production would use a least-privilege account.
- VMs talk to each other directly, so pfSense doesn't filter traffic between them. That's intended here.
- PowerShell script block events (4104) from the client aren't reaching Splunk yet, so the PowerShell detection relies on Sysmon alone.
- Splunk's clock appears to be a few hours off from the event timestamps, so "Last 24 hours" can come back empty. I search with a wider time range instead.
- WIN-CLIENT stopped getting a DHCP address from DC01 (DC01's DHCP looked healthy), so it's on a static address as a workaround. Cause not found yet.
- One variation of the encoded-PowerShell test (look-alike Unicode dashes) didn't run, so it's untested.
- The validation script covers one test and one detection so far.
- Three detections on a lab network isn't a tuned production ruleset. The false-positive checks are small.

## What I learned

- Building and troubleshooting a small Windows domain: AD, DNS, DHCP, domain join
- Firewalls and NAT: writing pfSense rules in the right order, then testing that they actually block what I think they block
- Linux server basics for running Splunk, and getting forwarders to deliver logs (including a permissions problem I had to track down in the forwarder's own logs)
- Detecting behavior instead of one exact command, and writing down what each detection misses
- Reading Sysmon and Windows Security events well enough to follow a process from parent to child
- PowerShell scripting against a REST API, and testing that a test can fail, not just pass

## How I used AI

I used Claude as a tutor and drafting assistant, and GitHub Copilot for a final consistency check across the repo. They helped me plan the lab, troubleshoot, explain concepts, and tighten the wording of the docs. I ran every test myself, the results come from my own logs, and the predictions are my own.

The validation script was built step by step with Claude as a guide: for each piece I chose between approaches and explained why, then typed, ran and debugged it myself. I couldn't have written it from scratch yet, and I'm still learning regex and scripting fundamentals. I've documented the searches and the script so I can explain what each piece does.

## Repo layout and docs

```
.
├── docs/           # network design, one page per VM, troubleshooting log
├── configs/        # Sysmon config (with README), inputs.conf, outputs.conf
├── detections/     # one file per detection
├── attack-runs/    # one file per test session
└── scripts/        # PowerShell: lab user creation, detection validation
```

- [Network design](docs/network-diagram.md) · [VM setup and troubleshooting log](docs/vm-setup.md)
- Per-VM build notes: [pfSense](docs/01-pfsense.md), [DC01](docs/02-active-directory.md), [WIN-CLIENT](docs/03-windows-client.md), [SPLUNK](docs/04-ubuntu.md)
- [Why I chose this Sysmon config](configs/sysmon/README.md) · [Validation script](scripts/README.md)

## References

[MITRE ATT&CK](https://attack.mitre.org/) · [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team) · [Invoke-AtomicRedTeam](https://github.com/redcanaryco/invoke-atomicredteam) · [Sysmon](https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon) · [sysmon-modular by Olaf Hartong](https://github.com/olafhartong/sysmon-modular) (MIT) · [Splunk docs](https://docs.splunk.com/) · [Splunk REST API](https://docs.splunk.com/Documentation/Splunk/latest/RESTREF/RESTsearch) · [pfSense docs](https://docs.netgate.com/pfsense/en/latest/)
