# Validator Health Watchdog — Validation Report

## 1. Overview

- Project: ierga Validator Toolkit
- Component: Validator Health Watchdog
- Script: `scripts/watchdog.sh`
- Tested commit: `d1680cc`
- Test date: December 10, 2026
- Network: GenLayer Clarke Testnet
- Node version: v0.6.1
- Environment: Ubuntu 24.04 LTS on WSL2
- Operating mode: Report-only
- License: MIT

## 2. Objective

Validate the watchdog's ability to detect validator availability failures, operational degradation, synchronization lag, event delivery problems and unreliable monitoring data without automatically restarting the validator.

## 3. Script Integrity

- Bash syntax validation: PASS
- File permissions: 700
- SHA-256:

```text
7a7150f87ba351375fe628ba06fb394f0d281bc3b6f43aeb14d19f2df1a97682
```

The checksum remained unchanged throughout testing.

## 4. Exit Code Classification

| Exit code | Classification |
|---|---|
| 0 | Healthy |
| 1 | Operational degradation |
| 2 | Critical condition |
| 3 | Configuration or diagnostic error |

## 5. Functional Test Results

| ID | Test scenario | Expected exit | Actual exit | Result |
|---|---|---:|---:|---|
| T01 | Healthy live validator | 0 | 0 | PASS |
| T02 | Inactive service | 2 | 2 | PASS |
| T03 | Unavailable health endpoint | 2 | 2 | PASS |
| T04 | Degraded GenVM LLM health | 1 | 1 | PASS |
| T05 | Excessive synchronization lag | 1 | 1 | PASS |
| T06 | Event delivery lagging | 1 | 1 | PASS |
| T07 | Event delivery stalled | 2 | 2 | PASS |
| T08 | Event router stuck | 2 | 2 | PASS |
| T09 | Malformed health response | 3 | 3 | PASS |
| T10 | Missing synchronization metric | 3 | 3 | PASS |
| T11 | Invalid configuration rejection | 3 | 3 | PASS |

Test T11 included negative thresholds, nonnumeric thresholds and non-local endpoint rejection.

Functional test groups passed: 11/11.

## 6. Additional Edge-Case Tests

| ID | Test scenario | Expected exit | Actual exit | Result |
|---|---|---:|---:|---|
| E01 | Duplicate synchronization metrics | 3 | 3 | PASS |
| E02 | Invalid numeric metric (NaN) | 3 | 3 | PASS |
| E03 | Metrics endpoint unavailable | 3 | 3 | PASS |
| E04 | Critical alert with unavailable metrics | 2 | 2 | PASS |

Additional edge-case tests passed: 4/4.

## 7. Operational Incident Context

Earlier on the same day, the validator experienced a temporary event delivery degradation identified as `events_delivery_lagging`.

The condition subsequently recovered without a manual restart.

This observation informed the watchdog's distinction between temporary event delivery lag, stalled event delivery and a stuck event router.

The watchdog was not responsible for the observed recovery. The underlying cause and any impact on consensus duties were not established.

## 8. Final Live Validator Verification

Verification timestamp: 2026-12-10T19:53:02+05:00

| Parameter | Observed result |
|---|---|
| Watchdog exit code | 0 |
| Overall health | Healthy |
| Healthy conditions | 15/15 |
| Unhealthy conditions | 0 |
| Blocks behind | 0 |
| Main PID | 2175 |
| Restart counter | 3 |
| Service state | Active |
| Service substate | Running |
| Current service memory | 981975040 bytes |
| Peak service memory | 2124296192 bytes |
| Available system RAM | 3.7 GiB |
| Swap usage | 112 KiB |
| WSL uptime | 35 hours 23 minutes |
| Additional validator restarts during testing | 0 |

## 9. Safety Controls

- Report-only operation.
- Local operations endpoint restriction.
- No automatic validator restart.
- No credential access.
- No validator configuration modifications during testing.
- Isolated simulated failure scenarios.
- Preservation of critical severity during secondary diagnostic failures.
- Rejection of missing, duplicate and invalid synchronization metrics.

## 10. Limitations

- Negative test scenarios were simulated using isolated command replacements.
- Testing was conducted in a single validator environment.
- The two-block synchronization threshold is a configurable toolkit policy, not an official GenLayer requirement.
- The watchdog checks reported health conditions but does not enforce a complete expected condition inventory.
- The synchronization parser supports a single integer-valued metric series and has not been validated against all Prometheus exposition formats.
- Missing dependency handling and additional health schema variations remain untested.
- Unattended systemd execution and long-term monitoring reliability remain unvalidated.
- Successful consensus participation, automatic recovery and uninterrupted network availability are not established by these tests.

## 11. Conclusion

All 15 selected functional and edge-case test groups passed.

The final live validator verification confirmed healthy operational conditions, zero synchronization lag and an unchanged process ID and restart counter.

The watchdog demonstrated correct diagnostic classification under the tested conditions without modifying or restarting the running validator.

**Validation status: PASS — selected test scenarios.**

**Release status: Experimental.**

---

ierga Validator Toolkit — MIT License
