# Network Design

```mermaid
flowchart LR
  NET((Internet)) -.->|"egress via NAT (VMnet8)"| GW
  HOST["Desktop<br/>host adapter 172.16.10.2"]
  subgraph Lab["Lab network 172.16.10.0/24 (VMnet2, host-only)"]
    SW{{"VMnet2 virtual switch"}}
    GW["pfSense<br/>LAN 172.16.10.1"]
    DC["DC01<br/>172.16.10.10<br/>AD, DNS, DHCP<br/>Sysmon, UF"]
    CL["WIN-CLIENT<br/>DHCP<br/>Sysmon, UF<br/>Atomic Red Team (planned)"]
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
- **`VMnet8` (NAT)** is used only by pfSense's WAN adapter, to reach the internet. NAT can also reach devices on my home network, which is why the pfSense private-range block (see Status below) is needed.
- **pfSense** has two adapters (WAN on `VMnet8`, LAN on `VMnet2`) and is the lab's only gateway. The other VMs have no direct path to the internet, so all outbound traffic goes through it.
- **My desktop** reaches the lab through the VMware host adapter on `VMnet2` (`172.16.10.2`, static), which I use for the pfSense and Splunk web interfaces. It's the one deliberate way into the lab, so I list it here and in the README's isolation section.

## Why the network is segmented

- **Containment:** Atomic Red Team runs real attack techniques. The lab sits on its own subnet, and the goal is that nothing in it can reach my home network or personal devices. That depends on the pfSense rules that are still being built (see Status).
- **Controlled egress:** The lab's only way out is through pfSense. Egress is currently allowed while I build; the plan is to replace that with a rule I turn on only for updates, and block outbound traffic the rest of the time.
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
| DC01 | pfSense | DNS (53) | DNS forwarder for external names |
| Lab VMs | pfSense | Default gateway | All outbound traffic |
| pfSense | Internet | Currently all outbound allowed; planned: DNS (53) and HTTP/HTTPS (80, 443) for updates only | Updates and downloads |
| Desktop | pfSense, SPLUNK | TCP 443 (pfSense GUI), TCP 8000 (Splunk web) | Management |

## Notes

- **Subnet choice:** I first planned `10.0.10.0/24` and moved to `172.16.10.0/24` to avoid overlap with `10.x` ranges common on campus networks and VPNs. The move was a precaution while I was troubleshooting, and I kept it because it's safer.
- **pfSense GUI timeout:** After setup, ping to the firewall worked but the web GUI timed out. The cause was the LAN adapter in the VM settings being left disconnected (Connect at power on was unticked). Lesson: check VM adapter state before suspecting the network.
- **Status:** The pfSense rules are not yet built: the block on private ranges (including my home network) and the updates-only egress toggle. Until the block is built and tested, the lab is not fully isolated from my home network. The README's Safety and isolation table tracks this.
