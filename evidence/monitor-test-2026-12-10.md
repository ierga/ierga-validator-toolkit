# Validator Monitoring Utility — Functional Test

## Test Information

- Date: December 10, 2026
- Time: 19:01:35 UTC+5
- Network: GenLayer Clarke Testnet
- Validator: ierga
- Node version: v0.6.1
- Platform: Ubuntu 24.04 / Windows WSL2
- Utility: scripts/monitor.sh

## Test Procedure

1. Download the published monitoring script from GitHub.
2. Validate Bash syntax using bash -n.
3. Execute the script against the running validator.
4. Inspect local metrics and system resource statistics.

## Test Results

| Test | Result |
|---|---|
| GitHub download | PASS |
| Bash syntax validation | PASS |
| Local metrics retrieval | PASS |
| Chain synchronization metrics | PASS |
| Consensus submission metrics | PASS |
| GenVM execution metrics | PASS |
| Memory statistics | PASS |
| CPU load statistics | PASS |
| Disk usage statistics | PASS |
| Script completion | PASS |

## Recorded Metrics

- Blocks behind: 1
- Successful epoch advances: 1
- Successful validator priming: 1
- GenVM self-tests: 2
- GenVM replay executions: 1
- GenVM replay execution time: 14.815 seconds
- GenVM duty executions: 0
- Total WSL memory: 4.8 GiB
- Available memory: 3.7 GiB
- Swap usage: 112 KiB
- System uptime: 34 hours 30 minutes
- CPU load averages: 0.14, 0.29, 0.37

## Terminal Evidence

```text
Syntax check PASSED

========================================
Monitoring check completed.
========================================
```

## Conclusion

The published monitoring utility successfully retrieved
local validator metrics and system resource statistics
from an active GenLayer Clarke validator.

The utility requires no validator restart or blockchain
transaction and does not modify node configuration.

## Limitations

This test validates the monitoring utility on one
reference environment.

The health endpoint response was not included in the
retained test output.

Replay execution does not establish successful
consensus participation.

Compatibility with other node versions and deployment
environments requires further testing.
