# Detections

Each file is one detection: what it catches, the search, what it misses, and how it was tested. The attack run that tested it is linked from each file.

| Detection | ATT&CK | Data source | Status | Tested in |
|---|---|---|---|---|
| [PowerShell encoded command](T1059.001-encoded-command.md) | T1059.001 | Sysmon EventCode 1 | Validated | [attack-runs/atomic-test-1.md](../attack-runs/atomic-test-1.md) |
| [Local account created with net user /add](T1136.001-net-user-add.md) | T1136.001 | Sysmon EventCode 1 | Validated | [attack-runs/atomic-test-2.md](../attack-runs/atomic-test-2.md) |
| [Local account created (4720)](T1136.001-local-account-created.md) | T1136.001 | Security 4720 | Validated | [attack-runs/atomic-test-2.md](../attack-runs/atomic-test-2.md) |

**Status:** Draft means it fired on the Atomic test but the normal-activity check is not finished. Validated means both are done.

Each file follows the same layout: Goal, Strategy, Detection (SPL), Technical context, Blind spots, False positives, Validation, Priority and response.
