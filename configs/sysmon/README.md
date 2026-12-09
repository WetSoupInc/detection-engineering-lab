# Sysmon configuration

## What this is
The Sysmon config installed on DC01 and WIN-CLIENT. Sysmon records detailed endpoint activity (process creation, network connections, image loads, registry changes) that the default Windows logs don't, and the Splunk forwarder ships it to the `windows` index.

## Source
- Config: Olaf Hartong's `sysmon-modular` (https://github.com/olafhartong/sysmon-modular?tab=readme-ov-file)
- License: MIT (copyright notice kept with the file)
- Version: 1.0
- Downloaded: 12-08-2026
- File in this repo: `sysmonconfig.xml`

## Why I chose it
I chose this config because it provides telemetry aligned with MITRE ATT&CK techniques, which supports detection engineering better than a more generic Sysmon deployment. I was deciding between this and Swift on Security, but it is less flexible for detection engineering. I had done a splunk project with Swift on Security but I think the logs were slightly too generic for this project, though I do think it still is very usable.

## Tradeoffs
- It logs more than a minimal config, so there is more noise and more data volume in Splunk. That's fine at lab scale, but it would need tuning in a real environment.
- I haven't tuned it yet. [I will update this when I do.]

## How it was installed
Installed from an elevated PowerShell on each host:

```powershell
.\Sysmon64.exe -accepting-eula -i .\sysmonconfig.xml
```

## How it connects to the rest of the lab
Sysmon writes to the `Microsoft-Windows-Sysmon/Operational` log. The forwarder's `inputs.conf` collects that log with `renderXml = true` and sends it to Splunk (`index = windows`). See [`../`] for the forwarder configs.
