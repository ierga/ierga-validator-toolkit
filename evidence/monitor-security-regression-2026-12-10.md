# Hardened Monitoring Utility — Security and Integration Validation

## Test Information

- Project: ierga Validator Toolkit
- Test date: December 10, 2026
- Network: GenLayer Testnet Clarke
- Validator moniker: ierga
- Node version: v0.6.1
- GenVM version: v0.6.0-rc17
- Environment: Ubuntu 24.04 / WSL2
- Component: scripts/monitor.sh
- Source commit: 047f97f
- License: MIT

## Objective

Validate the hardened monitoring utility against malformed endpoint responses, unsafe endpoint configuration, missing dependencies, operational failures and proxy interference.

## Script Integrity

Shebang validation: PASS

Bash syntax validation: PASS

SHA-256:

```text
e0acbb61209f2e2ca6a66e82aae122f4253b73de216fa1cda73d4c75087b0dd8
```

## Security Improvements

- Restriction to the local operations endpoint.
- Curl configuration isolation using `-q`.
- Explicit proxy bypass using `--noproxy '*'`.
- Connection and request timeouts.
- Structured JSON health response validation.
- Required dependency validation.
- Empty metrics response detection.
- Operational error classification.
- Restrictive default file permissions.

## Security Regression Tests

| Test | Expected exit code | Actual exit code | Result |
|---|---:|---:|---|
| Remote endpoint rejection | 2 | 2 | PASS |
| Malformed JSON | 2 | 2 | PASS |
| Missing health conditions | 2 | 2 | PASS |
| Empty health conditions | 2 | 2 | PASS |
| Invalid condition data type | 2 | 2 | PASS |
| Health endpoint unavailable | 2 | 2 | PASS |

Result: 6/6 passed.

## Functional Regression Tests

| Test | Expected exit code | Actual exit code | Result |
|---|---:|---:|---|
| Healthy node | 0 | 0 | PASS |
| Degraded node | 1 | 1 | PASS |
| Metrics endpoint unavailable | 2 | 2 | PASS |
| Empty metrics response | 2 | 2 | PASS |
| Missing metric families | 0 | 0 | PASS |

Required curl security arguments were confirmed for simulated health and metrics requests.

Result: 5/5 passed.

## Operational Regression Tests

| Test | Expected exit code | Actual exit code | Result |
|---|---:|---:|---|
| Missing required dependency | 2 | 2 | PASS |
| Metrics processing failure | 2 | 2 | PASS |
| Memory diagnostic failure | 2 | 2 | PASS |

Result: 3/3 passed.

## Live Monitoring Integration

Test time: approximately 20:42:37–20:42:39 UTC+5.

The hardened monitoring utility successfully retrieved actual validator health, chain synchronization metrics, consensus submission metrics, GenVM execution metrics and system diagnostics.

Actual exit code: 0.

Result: PASS.

## Proxy and Curl Configuration Protection

Temporary proxy environment variables and a temporary curl configuration were introduced to simulate an unavailable proxy.

Control request:

```text
curl: (7) Failed to connect to 127.0.0.1 port 1
Control exit code: 7
```

Hardened monitoring utility:

```text
Monitoring completed: NODE HEALTHY.
Actual exit code: 0
PROXY PROTECTION TEST: PASS
```

The hardened utility successfully accessed the local operations endpoint despite the supplied proxy and curl configuration settings.

Result: PASS.

## Actual Validator Health

```json
{
  "status": "healthy",
  "total_conditions": 15,
  "healthy_conditions": 15
}
```

Additional observations:

| Metric | Observed value |
|---|---|
| Blocks behind | 0 |
| Successful epoch advance submissions | 1 |
| Successful validator prime submissions | 1 |
| GenVM replay executions | 1 |
| GenVM self-test executions | 2 |
| GenVM duty executions | 0 |
| Available memory | 3.7 GiB |
| Swap usage | 112 KiB |

## Validator Service Stability

```text
MainPID=2175
NRestarts=3
ActiveState=active
SubState=running
```

The validator process ID and restart counter remained unchanged across the observed test checkpoints.

## Final Validation Summary

| Category | Passed |
|---|---:|
| Security regression | 6/6 |
| Functional regression | 5/5 |
| Operational regression | 3/3 |
| Live monitoring integration | 1/1 |
| Proxy protection | 1/1 |
| Total | 16/16 |

## Limitations

- WSL2 remains an experimental deployment environment.
- Regression tests use simulated responses and command failures.
- Proxy and curl configuration protection were tested together, not independently.
- Missing metric families are informational and do not trigger failure.
- Health validation evaluates reported conditions without enforcing a fixed condition inventory or freshness threshold.
- Metrics are not subjected to comprehensive Prometheus format validation.
- Successful monitoring does not establish successful consensus voting or reward eligibility.
- Production systemd integration was not exercised during these tests.
- Results do not constitute a comprehensive security audit.

## Conclusion

The hardened monitoring utility passed all 16 defined regression and integration tests. Actual validator health and synchronization were confirmed at the time of testing, with no observed additional validator restarts.

Production validator services and existing automation were left unchanged.
