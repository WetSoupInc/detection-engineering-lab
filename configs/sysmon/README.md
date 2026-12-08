# Sysmon configuration

## What this is
The Sysmon config installed on DC01 and WIN-CLIENT. Sysmon records detailed endpoint activity (process creation, network connections, image loads, registry changes) that the default Windows logs don't, and the Splunk forwarder ships it to the `windows` index.

## Source
- Config: Olaf Hartong's `sysmon-modular` ([repo link])
- License: MIT (copyright notice kept with the file)
- Version or commit: [fill in]
- Downloaded: [date]
- File in this repo: `sysmonconfig.xml`

## Why I chose it
I chose this config because it provides telemetry aligned with MITRE ATT&CK techniques, which supports detection engineering better than a more generic Sysmon deployment. [Add one sentence on why that mattered for this lab.]

## Tradeoffs
- It logs more than a minimal config, so there is more noise and more data volume in Splunk. That's fine at lab scale, but it would need tuning in a real environment.
- [What else did you notice? For example, which event types are most common, such as event ID 7 image loads.]
- I haven't tuned it yet. [Update this when you do.]

## How it was installed
Installed from an elevated PowerShell on each host:

```powershell
.\Sysmon64.exe -accepting-eula -i .\sysmonconfig.xml
```

## How it connects to the rest of the lab
Sysmon writes to the `Microsoft-Windows-Sysmon/Operational` log. The forwarder's `inputs.conf` collects that log with `renderXml = true` and sends it to Splunk (`index = windows`). See [`../`] for the forwarder configs.
