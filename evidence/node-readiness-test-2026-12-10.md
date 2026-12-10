# Node Readiness and Startup Protection — Validation Report

## 1. Overview

- Project: ierga Validator Toolkit
- Utility: `scripts/wait-for-node.sh`
- Tested revision: `5e364f4`
- Test date: December 10, 2026
- Network: GenLayer Clarke Testnet
- Node version: v0.6.1
- Environment: Ubuntu 24.04 LTS, WSL2, Windows 10
- Validation status: All eight planned functional tests passed

## 2. Objective

Validate a configurable readiness utility that prevents dependent operational tasks from proceeding when the validator service is inactive, the operations endpoint is unavailable, node health conditions are degraded, or chain synchronization exceeds the configured tolerance.

## 3. Validation Results

| ID | Test | Expected Exit | Actual Exit | Result |
|---|---|---:|---:|---|
| 01 | Healthy live validator | 0 | 0 | PASS |
| 02 | Simulated inactive service | 1 | 1 | PASS |
| 03 | Simulated unavailable endpoint | 1 | 1 | PASS |
| 04 | Simulated unhealthy conditions | 1 | 1 | PASS |
| 05 | Simulated excessive synchronization lag | 1 | 1 | PASS |
| 06 | Successful readiness after retry | 0 | 0 | PASS |
| 07 | Controlled readiness timeout | 1 | 1 | PASS |
| 08 | Invalid configuration handling | 2 | 2 | PASS |

Test 08 included four separate configuration rejection scenarios:

- Zero maximum attempts.
- Zero retry interval.
- Negative synchronization threshold.
- Non-local operations endpoint.

All four returned exit code 2.

## 4. Real Operational Incident

During live readiness validation, the utility initially rejected the validator because its synchronization lag exceeded the configured two-block threshold.

An extended test recorded synchronization lag between four and six blocks.

A subsequent test using a temporary ten-block tolerance also rejected readiness because the validator health endpoint reported degraded conditions.

Further diagnostics identified the following:

- Affected subsystem: `events.delivery`
- Reason: `events_delivery_lagging`
- Overall health: degraded
- Healthy conditions: 14 of 15
- Event delivery lag: 107 blocks
- Chain synchronization lag: 2 blocks
- Consecutive event delivery failures: 4
- No-progress duration: 0 seconds

The readiness utility correctly refused to declare the validator ready despite the service remaining active.

## 5. Incident Recovery

All timestamps are UTC+5.

| Time | Observation |
|---|---|
| 19:31:00 | Event delivery degradation began according to the health endpoint |
| 19:31:43 | Event delivery lag of 107 blocks confirmed |
| 19:32:21 | Healthy status observed |
| 19:34:28 | Twelve consecutive healthy observations completed |

The validator recovered without a manual restart or configuration change.

A subsequent live readiness test using the original two-block threshold succeeded on its first attempt:

```text
Readiness check 1/12

Node service is active.
All health conditions passed.
Blocks behind: 0
Node is ready.
Exit code: 0
```

The recovery was performed by the running validator, not by the readiness utility.

## 6. Retry Mechanism Validation

A controlled simulation supplied the following synchronization sequence:

| Attempt | Blocks Behind | Outcome |
|---|---:|---|
| 1 | 10 | Retry |
| 2 | 5 | Retry |
| 3 | 0 | Ready |

The utility returned exit code 0 after the third attempt without exhausting the configured five-attempt limit.

## 7. Timeout Validation

- Maximum attempts: 3
- Retry interval: 2 seconds
- Observed endpoint calls: 3
- Observed elapsed time: 4 seconds
- Final exit code: 1

The utility correctly terminated after exhausting the configured attempts.

## 8. Operational Safety

The negative tests used isolated temporary directories containing simulated systemctl and curl commands.

No actual validator service was stopped during testing.

Observed service status before and after the tests:

| Parameter | Before | After |
|---|---|---|
| Main PID | 2175 | 2175 |
| Restart counter | 3 | 3 |
| Active state | active | active |

No production service configuration was modified.

## 9. Security and Configuration Controls

The tested utility includes:

- Local operations endpoint restriction.
- Local HTTP proxy bypass.
- Disabled default curl configuration loading.
- Numeric configuration validation.
- Dependency availability checks.
- Configurable synchronization tolerance.
- Configurable retry limits.
- Explicit readiness exit codes.
- No requirement for operator private keys or authentication tokens.

## 10. Exit Codes

| Code | Meaning |
|---|---|
| 0 | Readiness requirements satisfied |
| 1 | Readiness attempts exhausted |
| 2 | Invalid configuration or missing dependency |

## 11. Limitations

- Validation was conducted on one Clarke validator environment.
- The two-block default tolerance is a toolkit design choice, not a verified official GenLayer requirement.
- The synchronization parser expects exactly one matching integer-valued metric.
- The health predicate checks reported conditions but does not independently enforce a complete list of expected conditions.
- Missing dependencies, malformed health responses, unavailable metrics and ambiguous metric series require additional testing.
- Real HTTP request duration can extend the total readiness waiting time beyond the configured retry intervals.
- The underlying cause of the temporary event delivery degradation was not conclusively established.
- Successful consensus participation and absence of missed duties were not established.
- Unattended systemd integration of this toolkit revision remains unvalidated.
- Production compatibility across other environments and node versions remains unverified.

## 12. Conclusion

All eight planned functional test categories passed, including four configuration validation scenarios.

The utility demonstrated successful readiness detection, controlled failure handling, retry behavior and rejection of degraded operational conditions.

A real validator health incident additionally demonstrated the importance of checking overall node health rather than relying solely on chain synchronization metrics.

The utility remains experimental pending further integration and compatibility testing.

---

Project: ierga Validator Toolkit

License: MIT
