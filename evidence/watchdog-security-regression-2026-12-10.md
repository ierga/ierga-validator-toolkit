# Hardened Validator Watchdog — Security and Integration Validation

## Test Information

- Project: ierga Validator Toolkit
- Test date: December 10, 2026
- Network: GenLayer Testnet Clarke
- Validator moniker: ierga
- Node version: v0.6.1
- GenVM version: v0.6.0-rc17
- Environment: Ubuntu 24.04 / WSL2
- Component: scripts/watchdog.sh
- Source commit: e871ec6
- License: MIT
- Operating mode: Report-only

## Objective

Validate the hardened validator watchdog against unsafe configuration, malformed health responses, systemd communication failures, synchronization problems, event delivery degradation, metric parsing failures and proxy interference.

The watchdog is intentionally designed to report operational problems without automatically restarting the validator.

## Script Integrity

- Shebang validation: PASS
- Bash syntax validation: PASS
- Local file permissions: 700
- File owner: genlayer

SHA-256:

```text
11f6b74d104a06577809af49a65ba189d3f5527fe135a606ad8d43cee9f452c1
```

## Security Improvements

- Restriction to the local operations endpoint.
- Systemd service name validation.
- Explicit systemctl argument separation.
- Curl configuration isolation.
- Explicit proxy bypass.
- Connection and request timeouts.
- Restrictive default file permissions.
- Single-document JSON response validation.
- Structured health condition validation.
- Synchronization metric parsing with optional timestamps.
- Duplicate synchronization metric rejection.
- Critical alert preservation during metrics failures.
- Explicit operational failure classification.
- Report-only operation without automatic validator restarts.

## Exit Code Architecture

| Exit code | Severity | Description |
|---:|---|---|
| 0 | INFO | Watchdog health check passed |
| 1 | WARNING | Operational degradation detected |
| 2 | CRITICAL | Manual investigation required |
| 3 | ERROR | Configuration or diagnostic failure |

## Security Regression Tests

| Test | Expected exit code | Actual exit code | Result |
|---|---:|---:|---|
| Remote endpoint rejection | 3 | 3 | PASS |
| Service name argument injection | 3 | 3 | PASS |
| Invalid synchronization threshold | 3 | 3 | PASS |
| Missing systemd service | 3 | 3 | PASS |
| Systemctl operational failure | 3 | 3 | PASS |
| Malformed JSON | 3 | 3 | PASS |
| Multiple JSON objects | 3 | 3 | PASS |
| Empty health conditions | 3 | 3 | PASS |
| Invalid condition data type | 3 | 3 | PASS |

Result: 9/9 passed.

## Functional Regression Tests

| Test | Expected exit code | Actual exit code | Result |
|---|---:|---:|---|
| Healthy validator | 0 | 0 | PASS |
| Inactive service | 2 | 2 | PASS |
| Health endpoint unavailable | 2 | 2 | PASS |
| Degraded health | 1 | 1 | PASS |
| Event delivery lagging | 1 | 1 | PASS |
| Event delivery stalled | 2 | 2 | PASS |
| Event router stuck | 2 | 2 | PASS |
| Excessive synchronization lag | 1 | 1 | PASS |
| Timestamped synchronization metric | 0 | 0 | PASS |
| Missing synchronization metric | 3 | 3 | PASS |
| Duplicate synchronization metric | 3 | 3 | PASS |
| Critical alert combined with metrics failure | 2 | 2 | PASS |

Result: 12/12 passed.

The watchdog preserved the critical event delivery classification when a subsequent metrics endpoint request failed.

## Operational Regression Tests

| Test | Expected exit code | Actual exit code | Result |
|---|---:|---:|---|
| Missing required dependency | 3 | 3 | PASS |
| Empty metrics response | 3 | 3 | PASS |
| Negative synchronization metric | 3 | 3 | PASS |
| Invalid metric timestamp | 3 | 3 | PASS |
| Metrics endpoint unavailable | 3 | 3 | PASS |
| AWK processing failure | 3 | 3 | PASS |

Result: 6/6 passed.

## Live Watchdog Integration

Test time: December 10, 2026, 20:56:46–20:56:51 UTC+5.

```text
[INFO] Node service is active.
[INFO] All reported health conditions passed.
[INFO] Chain synchronization acceptable: 0 blocks.
[INFO] Watchdog check passed.
No automatic restart performed.
Actual exit code: 0
LIVE WATCHDOG TEST: PASS
```

The hardened watchdog successfully retrieved and evaluated actual validator service status, health conditions and synchronization metrics.

Result: PASS.

## Proxy and Curl Configuration Protection

A temporary curl configuration and proxy environment variables were introduced to simulate an unavailable proxy.

Unprotected control request:

```text
curl: (7) Failed to connect to 127.0.0.1 port 1
Control exit code: 7
```

Hardened watchdog:

```text
[INFO] Node service is active.
[INFO] All reported health conditions passed.
[INFO] Chain synchronization acceptable: 0 blocks.
[INFO] Watchdog check passed.
No automatic restart performed.
Actual exit code: 0
PROXY PROTECTION TEST: PASS
```

Protected test time: 20:56:51–20:56:55 UTC+5.

Result: PASS.

## Actual Validator Health

```json
{
  "status": "healthy",
  "total_conditions": 15,
  "healthy_conditions": 15
}
```

| Metric | Observed value |
|---|---|
| Synchronization lag | 0 blocks |
| Configured maximum lag | 2 blocks |
| Healthy conditions | 15/15 |
| Watchdog operating mode | Report-only |

## Validator Service Stability

Service status before and after live testing:

```text
MainPID=2175
NRestarts=3
ActiveState=active
SubState=running
```

The validator process ID and restart counter remained unchanged across the observed test checkpoints.

## Systemd Template Security Review

The existing watchdog service and timer templates were inspected.

| Configuration | Value |
|---|---|
| Service type | oneshot |
| Execution user | genlayer |
| Execution group | genlayer |
| Startup delay | 2 minutes |
| Monitoring interval | 5 minutes |
| Execution timeout | 60 seconds |
| UMask | 0077 |
| NoNewPrivileges | true |
| PrivateTmp | true |
| ProtectSystem | strict |
| ProtectHome | read-only |
| Logging | systemd journal |

No template changes were required for the tested script implementation. Runtime execution under these systemd restrictions remains to be validated.

## Final Validation Summary

| Category | Passed |
|---|---:|
| Security regression | 9/9 |
| Functional regression | 12/12 |
| Operational regression | 6/6 |
| Live watchdog integration | 1/1 |
| Proxy protection | 1/1 |
| Total | 29/29 |

## Limitations

- WSL2 remains an experimental validator deployment environment.
- Regression tests use simulated endpoint responses and system command failures.
- The two-block synchronization threshold is a configurable toolkit policy, not an official GenLayer requirement.
- Metric parsing is not a comprehensive Prometheus parser.
- Optional metric timestamps are parsed but metric freshness is not independently verified.
- Health validation does not enforce a fixed inventory of required health conditions.
- Proxy and curl configuration protection were tested together rather than independently.
- Simulated systemctl exit codes do not cover every possible systemd failure.
- The watchdog intentionally does not perform automatic restarts or failover.
- Runtime integration with the toolkit systemd service and timer was not exercised.
- Successful watchdog checks do not establish successful consensus participation or reward eligibility.
- These results do not constitute a comprehensive security audit.

## Conclusion

The hardened validator watchdog passed all 29 defined regression and integration tests.

Actual validator health and synchronization were confirmed during live testing. No additional validator restarts were observed.

Production validator services and existing automation were left unchanged.
