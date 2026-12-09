# Network Design

```mermaid
flowchart LR
  NET((Internet)) -.->|"egress via NAT (VMnet8), toggle off by default"| GW
  HOST["Desktop<br/>host adapter 172.16.10.2"]
  subgraph Lab["Isolated lab network 172.16.10.0/24 (VMnet2, host-only)"]
    SW{{"VMnet2 virtual switch"}}
    GW["pfSense<br/>LAN 172.16.10.1"]
    DC["DC01<br/>172.16.10.10<br/>AD, DNS, DHCP<br/>Sysmon, UF"]
    CL["WIN-CLIENT<br/>DHCP<br/>Sysmon, UF<br/>Atomic Red Team"]
    SP["SPLUNK<br/>172.16.10.20<br/>Ubuntu"]
    GW --- SW
    SW --- DC
    SW --- CL
    SW --- SP
    CL <-->|DNS, Kerberos, LDAP| DC
    DC -->|9997| SP
    CL -->|9997| SP
  end
  HOST --- SW
```

## Overview

The lab runs on a private virtual network so the VMs can talk to each other without sitting on my home LAN. In VMware Workstation:

- **`VMnet2` (host-only)** is the lab network, `172.16.10.0/24`, with VMware's DHCP turned off. DC01, WIN-CLIENT, and SPLUNK each have a single adapter, connected only to `VMnet2`. Traffic between these VMs stays on the virtual switch and doesn't pass through pfSense.
- **`VMnet8` (NAT)** is used only by pfSense's WAN adapter, to reach the internet. NAT can also reach devices on the network my desktop is on, which is why pfSense blocks private ranges (see [Firewall rules](#firewall-rules)).
- **pfSense** has two adapters (WAN on `VMnet8`, LAN on `VMnet2`) and is the lab's only gateway. The other VMs have no direct path to the internet, so all outbound traffic goes through it.
- **My desktop** reaches the lab through the VMware host adapter on `VMnet2` (`172.16.10.2`, static), which I use for the pfSense and Splunk web interfaces. It's the one deliberate way into the lab, so I list it here and in the README's isolation section.

## Why the network is segmented

- **Containment:** Atomic Red Team runs real attack techniques. The lab sits on its own subnet, and pfSense blocks it from reaching any private network, including the one my desktop is on.
- **Controlled egress:** The lab's only way out is through pfSense, and internet access is off by default. I turn on a single toggle rule when I need updates or downloads, then turn it off again.
- **Realistic design:** Production environments separate networks by function, and this mirrors that.
- **Clean data:** Only lab traffic shows up in my logs, so detections aren't polluted by home devices.

## Addressing

| Host | IP | Role |
|---|---|---|
| pfSense (LAN) | 172.16.10.1 | Gateway / firewall |
| pfSense (WAN) | DHCP from VMware NAT | Internet access |
| DC01 | 172.16.10.10 (static) | AD, DNS, DHCP |
| SPLUNK | 172.16.10.20 (static) | Log collection |
| WIN-CLIENT | DHCP from DC01 (`172.16.10.100-200`) | Attack target |
| Host adapter (desktop) | 172.16.10.2 (static) | Management access |

## Key traffic

| From | To | Port / Protocol | Why |
|---|---|---|---|
| DC01, WIN-CLIENT | SPLUNK | TCP 9997 | Forwarders ship logs |
| WIN-CLIENT | DC01 | DNS (53), Kerberos (88), LDAP (389) | Domain authentication |
| WIN-CLIENT | DC01 | DHCP (UDP 67/68) | Address lease |
| Lab VMs | pfSense | DNS (53) | Allowed by rule 1 |
| Lab VMs | Any private range | Any | Blocked and logged (rule 2) |
| Lab VMs | Internet | Any | Only while the egress toggle is on (rule 3) |
| Desktop | pfSense, SPLUNK | TCP 443 (pfSense GUI), TCP 8000 (Splunk web) | Management |

## Firewall rules

Rules on the pfSense **LAN** interface, processed top to bottom, first match wins. Anything that matches no rule is blocked.

| # | Action | Source | Destination | Purpose |
|---|---|---|---|---|
| - | Pass | Any | LAN address, 80/443 | Built-in anti-lockout (GUI access) |
| 1 | Pass | LAN subnets | This firewall, TCP/UDP 53 | DNS |
| 2 | Block (logged) | LAN subnets | Alias `RFC1918` (`10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`) | Keep the lab off any private network |
| 3 | Pass, **disabled by default** | LAN subnets | Any | Egress toggle for updates |

The default "allow LAN to any" rules for IPv4 and IPv6 are disabled. The rules sit on LAN because lab traffic enters pfSense there, and the block sits above the toggle so it applies even when internet access is on.

## Isolation test results

Tested 2026-12-09 from WIN-CLIENT.

| Test | Egress toggle off | Egress toggle on |
|---|---|---|
| Ping my desktop's network gateway (private range) | Blocked | Blocked |
| TCP port 80 to that gateway | Blocked | Blocked |
| Ping `8.8.8.8` (internet) | Blocked | Works |
| Ping DC01 and SPLUNK (lab) | Works | Works |
| Logs still reaching Splunk | Yes | Yes |
| pfSense and Splunk web UIs from my desktop | Work | Work |

Blocked attempts appear in the pfSense firewall log.

## Notes

- **Subnet choice:** I first planned `10.0.10.0/24` and moved to `172.16.10.0/24` to avoid overlap with `10.x` ranges common on campus networks and VPNs. The move was a precaution while I was troubleshooting, and I kept it because it's safer.
- **pfSense GUI timeout:** After setup, ping to the firewall worked but the web GUI timed out. The cause was the LAN adapter in the VM settings being left disconnected (Connect at power on was unticked). Lesson: check VM adapter state before suspecting the network.
- **VM-to-VM traffic:** pfSense doesn't filter traffic between lab VMs, since it stays on the `VMnet2` switch. That's intended, because the attack techniques run against lab machines.
