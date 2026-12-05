# Lab Glossary

Plain-language meanings of the terms used in the detection lab, with what each one is in this lab.

## Networking basics

| Term | Plain meaning | In this lab |
|---|---|---|
| IP address | A device's address on a network | pfSense `172.16.10.1`, DC01 `172.16.10.10`, SPLUNK `172.16.10.20` |
| Subnet / `/24` | A group of addresses that can talk directly. `/24` means the first three numbers are the network and the last is the host | `172.16.10.0/24`, so `172.16.10.1` to `.254` |
| Private ranges | Address blocks never routed on the public internet: `10.0.0.0/8`, `172.16.0.0/12` (172.16 to 172.31), `192.168.0.0/16` | The lab uses `172.16.10.x` to avoid overlap with campus and VPN `10.x` ranges |
| Gateway | The device a machine sends traffic to when the destination is outside its own subnet | pfSense at `172.16.10.1` |
| Static IP | An address you set by hand and that never changes | pfSense, DC01, SPLUNK |
| DHCP | A service that hands addresses out automatically (scope = the range, lease = how long a client keeps one, options = extras like gateway and DNS) | DC01 hands out `172.16.10.100-200` to clients |
| DNS | Turns names into IP addresses (a record is one name-to-address entry) | DC01 answers for `lab.internal` |
| DNS forwarder | A DNS server passes names it doesn't own to another server | DC01 forwards everything else to pfSense |
| MAC address | A network card's hardware address, used on the local network | Used to tell pfSense's WAN and LAN adapters apart |
| ARP | How a machine learns the MAC address that goes with an IP on its local network | If ARP fails, nothing else works |
| Ping (ICMP) | A basic "are you there" test. It working doesn't prove a service is reachable | Ping worked while the pfSense web GUI timed out |
| Port / TCP | A numbered door on a machine where a service listens | 443 (pfSense GUI), 9997 (Splunk forwarders), 8000 (Splunk web) |
| Firewall | Filters traffic by rules | pfSense |
| Egress | Traffic leaving a network | Controlled at pfSense, limited to updates only (planned) |
| Segmentation | Splitting a network so one part can't freely reach another | The lab is walled off from the home network |

## VMware

| Term | Plain meaning | In this lab |
|---|---|---|
| Host / guest | The real computer vs the virtual machines running on it | Desktop is the host, the VMs are guests |
| Virtual switch (`VMnet`) | A software switch VMs plug into | `VMnet2` and `VMnet8` |
| Host-only | A private switch with no path out | `VMnet2`, the lab network |
| NAT | The VM shares the host's internet connection through a virtual router | `VMnet8`, used only by pfSense's WAN |
| Bridged | The VM sits directly on the real network | Not used, because it would expose the lab to the home network |
| Host virtual adapter | The host's own connection to a VMnet | `172.16.10.2`, the one deliberate way into the lab |
| Snapshot | A saved state you can roll back to | `pfsense-baseline`, `dc01-ad-built` |
| VMware Tools | Guest add-ons for drivers and integration | Installed in each VM |
| UEFI / vTPM | Modern firmware and a virtual security chip, required by Windows 11 | Needed for WIN-CLIENT |

## Active Directory

| Term | Plain meaning | In this lab |
|---|---|---|
| Active Directory (AD DS) | Microsoft's directory of users, computers, and groups | The core of DC01 |
| Domain / forest | The managed group of accounts and machines (a forest is the top-level container) | `lab.internal` |
| Domain controller (DC) | The server that holds AD and authenticates logins | DC01 |
| OU | A folder in AD for organizing objects | `LabUsers`, `LabComputers`, `LabGroups` |
| Group | A collection of users for assigning access | `IT`, `Finance` |
| `SamAccountName` / UPN | A user's short login name vs the email-style login | `asmith` vs `asmith@lab.internal` |
| Kerberos | The ticket-based login protocol AD uses (port 88) | Clients authenticate to DC01 with it |
| LDAP | The protocol for querying the directory (port 389) | Clients look up AD objects with it |
| Authorizing DHCP | Registering a DHCP server in AD so only approved servers can run | Done with `Add-DhcpServerInDC` |
| Clock skew | Time differences between machines, which break Kerberos | A first thing to check if a domain join or login fails oddly |

## Detection

| Term | Plain meaning | In this lab |
|---|---|---|
| Telemetry | Data about what's happening on a system | Sysmon and Windows event logs |
| Sysmon | A Microsoft tool that logs detailed process, network, and file activity | On DC01 and WIN-CLIENT |
| Universal Forwarder (UF) | A small Splunk agent that ships logs to Splunk | Sends to `172.16.10.20:9997` |
| Splunk / SPL | The log search platform and its query language | SPLUNK VM |
| Index / sourcetype | Where Splunk stores data, and a label for its format | Checked with `index=* \| stats count by host, sourcetype` |
| MITRE ATT&CK | A catalog of attacker techniques, each with an ID like T1059.001 | Every detection maps to one |
| Atomic Red Team | A library of small, safe attack simulations | Runs on WIN-CLIENT |
| Detection | A saved search that flags a specific behavior | The thing the project builds and tests |

## PowerShell

| Term | Plain meaning | In this lab |
|---|---|---|
| Cmdlet | A PowerShell command, always `Verb-Noun` | `New-ADUser`, `Get-DhcpServerv4Scope` |
| Parameter | A setting for a cmdlet, starting with `-` | `-Name`, `-Path` |
| Variable | A labeled box holding a value (`$base`). Gone when the session ends | `$base`, `$pw` |
| Loop (`ForEach-Object`) | Run the same code once per item | Creates one user per CSV row |
| Pipeline (`\|`) | Passes the output of one command into the next | `Import-Csv ... \| ForEach-Object` |
| `$_` | The current item inside a loop | `$_.Sam` is the current row's `Sam` |
| `-WhatIf` | Shows what a command would do without doing it | Safe way to test |
| Script (`.ps1`) | Commands saved in a file | `scripts/New-LabUsers.ps1` |
| Tab completion | Press Tab to finish cmdlet and parameter names | Prevents most typos |
