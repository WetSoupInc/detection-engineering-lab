# Attack runs

Each file is one session of running Atomic Red Team tests in the lab: what I predicted, what I ran, what showed up in Splunk, and whether the detection fired. The detection itself lives in [detections/](../detections/).

| Run | Date | Technique | Tests | Detections tested |
|---|---|---|---|---|
| [atomic-test-1.md](atomic-test-1.md) | 2026-12-11 | T1059.001 PowerShell | 15 | [encoded command](../detections/T1059.001-encoded-command.md) |
| [atomic-test-2.md](atomic-test-2.md) | 2026-12-12 | T1136.001 Local account | 4, 5 | [net user /add](../detections/T1136.001-net-user-add.md), [account created (4720)](../detections/T1136.001-local-account-created.md) |

Each file follows the same layout: Setup, What the test does, Prediction (written before running), What I ran, What happened, Prediction vs result, Detection result, Cleanup, Notes. Screenshots are in [images/](images/).
