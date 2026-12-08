# SPLUNK: Log Collection and Search

## Overview
Ubuntu Server running Splunk Enterprise. It is the central place where logs from the lab machines land and where detections are written and tested. Reached from the host at `http://172.16.10.20:8000`.

## Why it's needed
It collects Sysmon and Windows event logs from DC01 and WIN-CLIENT so I can write and test detections against real attack data. Without a central log store, each detection would mean logging into each machine and reading Event Viewer by hand.

## Specs
| | |
|---|---|
| OS | Ubuntu Server [24.04.x] LTS |
| Hostname | `splunk` |
| CPU | 4 vCPU |
| RAM | 8 GB |
| Disk | 80 GB (root volume extended to use the full disk) |
| Network | 1 adapter on VMnet2 (lab network) |
| IP | 172.16.10.20 (static) |
| Software | Splunk Enterprise 10.6.2.5, trial |

## Setup
1. Created the VM with the network adapter on VMnet2 and the isolation settings (shared folders, drag-and-drop, copy-paste) turned off before first boot.
2. Installed Ubuntu Server with OpenSSH and no extra snaps. Let it take a DHCP lease from DC01 first, which also confirmed DHCP was working.
3. Set the static IP 172.16.10.20/24 in netplan (gateway 172.16.10.1, DNS 172.16.10.10) and verified it could reach pfSense, DC01, the internet and resolve `dc01.lab.internal`.
4. Installed `open-vm-tools` for VMware integration.
5. Extended the root volume. The installer left it at about 39 GB on an 80 GB disk, so I grew the logical volume into the free space with `lvextend -r`.
6. Installed Splunk Enterprise from the `.deb`, ran it as a `splunk` user, and enabled start on boot.
7. Enabled receiving on port **9997**, which is where the Universal Forwarders will send logs.
8. Created the index `[windows]` for Windows and Sysmon events.
9. Turned on `ufw` with rules that allow SSH (22), the web UI (8000), receiving (9997) and the management API (8089) **only from 172.16.10.0/24**.
10. Tested: ports listening with `ss -tlnp`, web UI loads from the host, and the ports are reachable from a Windows VM.
11. Snapshot: `splunk-installed`.


Test on the DC that the connection between the Ubuntu Server and it is real
<img width="938" height="403" alt="image" src="https://github.com/user-attachments/assets/1ba04102-0e07-4bf1-b6f3-e5f35045265e" />

---

Logs arriving to splunk, which is located on the ubuntu server.

<img width="1142" height="484" alt="image" src="https://github.com/user-attachments/assets/54dae8af-8044-453c-9fe9-9222c7db9c1e" />

---

### Why these choices
- **Static IP:** the forwarders point at a fixed address, so it can't change.
- **Port 9997:** receiving port the Universal Forwarders send to. 8000 is the web UI and 8089 is the management API that my PowerShell scripts will use to run searches.
- **Firewall limited to the lab subnet:** Splunk has no reason to accept connections from anywhere else.
- **Separate index:** keeps lab data in one place and makes searches faster and cleaner (`index=windows`).
- **Ubuntu Server:** Splunk supports it, it's LTS, and it has no desktop, so the RAM goes to Splunk.

### Commands I used and what they do
| Command | What it does |
|---|---|
| `sudo` | Run the command as administrator |
| `apt update` / `apt upgrade` | Refresh the package list / install updates |
| `ip a` | Show network interfaces and IPs (like `ipconfig`) |
| `netplan apply` | Apply the network config file |
| `df -h /` | Show disk space on the root volume |
| `vgs` / `lvextend -r` | Show free space in the volume group / grow the logical volume and its filesystem |
| `dpkg -i` | Install a `.deb` package |
| `ss -tlnp` | Show which ports are listening and which program owns them |
| `ufw allow ... / ufw status` | Add and view firewall rules |
| `systemctl status Splunkd` | Check whether the Splunk service is running |

## Notes
- **No errors on this build.** The DC01 and client setups gave me practice at reading what went wrong, and the checklist this time covered the known traps.
- **Disk size:** the default LVM layout only used about half the disk (39 GB of 80 GB). Splunk needs room, so I extended it before installing. The disk has layers: physical disk, volume group, logical volume, filesystem. The volume group had free space that the logical volume wasn't using.
- **Open item:** the lab still has open egress on pfSense. Isolation rules (block private ranges toward my home network) are built after the forwarders work and before any attack tests.
- **Still shaky:** the Linux commands. I understand the setup and the tests better than the command syntax. I want to mess around with commands more on the server. I am doing the Linux Upscale Challenge outside of this, so I'm hoping that it will help.
