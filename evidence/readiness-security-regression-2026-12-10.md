# Hardened Node Readiness Utility — Validation Evidence

## Test Environment

- Date: 2026-12-10
- Project: ierga Validator Toolkit
- Network: GenLayer Clarke Testnet
- Operating system: Ubuntu 24.04 LTS
- Deployment environment: WSL2 (experimental)
- Node version: v0.6.1
- Utility: `scripts/wait-for-node.sh`
- Execution mode: Read-only

## Script Integrity

SHA-256:

`ed1e5c46bf6e70a876f3cdf197bf22ca4bff8f7b2bd1d468daf3aee4e25c4752`

- Bash syntax validation: PASS
- Shebang validation: PASS
- Executable permissions: 700

## Security Improvements

- Local-only operations endpoint enforcement.
- Systemd service name validation.
- Protection against service option injection and wildcard input.
- Bounded numeric configuration validation.
- Curl configuration and proxy bypass protection.
- Explicit connection and request timeouts.
- Strict single-document JSON validation.
- Health response structure validation.
- Synchronization metric uniqueness and value validation.
- Support for integer metric timestamps.
- Explicit AWK and retry failure handling.
- Read-only operation without automatic service restarts.

## Regression Results

| Test category | Passed | Total |
|---|---:|---:|
| Security configuration | 11 | 11 |
| Service and health validation | 14 | 14 |
| Synchronization metrics | 17 | 17 |
| Retry and operational failures | 6 | 6 |
| Live readiness integration | 1 | 1 |
| Proxy protection | 1 | 1 |
| **Total** | **50** | **50** |

## Exit Code Contract

| Exit code | Meaning |
|---|---|
| 0 | Node readiness confirmed |
| 1 | Readiness timeout |
| 2 | Configuration, dependency or operational error |

## Retry Validation

Successfully simulated recovery from:

- Inactive node service.
- Unavailable health endpoint.
- Excessive synchronization lag.

Invocation counts matched expectations.

Missing dependencies, AWK failures and interrupted retry operations produced the expected error codes.

## Live Integration Results

- Readiness attempt: 1/12
- Maximum permitted synchronization lag: 2 blocks
- Actual synchronization lag: 0 blocks
- Healthy conditions: 15/15
- Live readiness exit code: 0
- Unprotected curl control exit code: 7
- Protected readiness exit code: 0
- Proxy protection: PASS

## Validator Stability

| Property | Before | After |
|---|---|---|
| MainPID | 2175 | 2175 |
| NRestarts | 3 | 3 |
| ActiveState | active | active |
| SubState | running | running |

No validator restart was performed during testing.

Production services, timers and configuration remained unchanged.

## Local Evidence Directories

- `readiness-security.L3bYyD`
- `readiness-health-regression.34W2pH`
- `readiness-metrics-regression.wvUcjX`
- `readiness-retry-regression.4zOMqd`
- `readiness-live-regression.SVCW9d`

## Limitations

- WSL2 remains an experimental deployment environment.
- The two-block synchronization threshold is a toolkit policy, not an official GenLayer requirement.
- Health validation checks all reported conditions but does not enforce a fixed condition inventory or response freshness.
- Synchronization metric validation is not a complete Prometheus exposition parser.
- Systemd return codes may vary between environments.
- Retry duration includes endpoint request execution time.
- Proxy environment variables and curl configuration overrides were tested together.
- These results do not constitute a comprehensive security audit or production certification.

## Final Result

**PASS — 50/50 defined validation checks completed successfully.**

The hardened readiness utility demonstrated correct behavior under the tested normal, degraded, malformed-response, configuration-error and operational-failure scenarios without interrupting the running validator.
