# Hardened Automatic Snapshot Recovery — Validation Report

## Test Environment

- Date: December 10, 2026
- Project: ierga Validator Toolkit
- Network: GenLayer Clarke Testnet
- Operating system: Ubuntu 24.04 LTS / WSL2
- Node version: v0.6.1
- Testing method: isolated regression testing and live integration

## Objective

Validate the hardened automatic snapshot recovery utility, including security controls, concurrency protection, operational error classification, failure handling, and integration with the hardened snapshot creation and verification utilities.

## Regression Test Results

| Test | Expected Exit Code | Result |
|---|---:|---|
| Remote endpoint rejection | 2 | PASS |
| Invalid directory path | 2 | PASS |
| Symbolic link directory rejection | 2 | PASS |
| Inaccessible directory rejection | 2 | PASS |
| Unsafe recovery lock rejection | 2 | PASS |
| Concurrent recovery prevention | 3 | PASS |
| Operational lock failure | 2 | PASS |
| Existing valid snapshot | 0 | PASS |
| Unsafe snapshot verification | 2 | PASS |
| Unhealthy node | 4 | PASS |
| Unavailable operations endpoint | 4 | PASS |
| Snapshot creation failure | 5 | PASS |
| Post-recovery verification failure | 6 | PASS |

Regression result: 13/13 cases passed following a corrected retest.

The initial post-recovery verification test contained malformed simulated JSON. The utility correctly rejected the malformed response with exit code 4. After correcting and validating the test fixture, the intended post-recovery verification failure returned exit code 6.

## Live Integration Test

The hardened recovery utility was executed against a running GenLayer Clarke validator using an isolated snapshot directory.

Results:

- Node readiness confirmed.
- Initial synchronization lag: 1 block.
- Missing daily snapshot correctly detected.
- Node health validation passed.
- Snapshot successfully recreated.
- Archive integrity verified.
- Independent SHA-256 verification passed.
- Repeated recovery correctly skipped unnecessary snapshot creation.
- Snapshot and checksum permissions: 0600.
- Snapshot directory permissions: 0700.

Generated archive:

`clarke-genvm-20261210-203553.tar.gz`

Archive size: approximately 1.9 MiB.

Live integration result: PASS.

## Validator Stability

| Parameter | Observed Result |
|---|---|
| Main PID | 2175 |
| Restart count | 3, unchanged |
| Active state | active |
| Substate | running |
| Overall node health | healthy |
| Healthy conditions | 15/15 |

No validator restart or live service configuration change was performed during this test.

## Tested Script SHA-256 Checksums

create-snapshot.sh:

`566961b21e20659ec90fd711a4bd8fcf1ed1caea818424d4f44d028fefc2b1f4`

check-daily-snapshot.sh:

`4d15e65a920c44f4bbf7222f7ca9016674f738c6b97cc05aa8d8db0fdd86d848`

recover-daily-snapshot.sh:

`2d2af2044902261b3603e5bbb0e66ff307762ebca3685a6f5e942fe486530a35`

## Security Improvements

- Local-only operations endpoint enforcement.
- Proxy bypass and curl configuration isolation.
- Unsafe recovery lock rejection.
- Explicit operational error classification.
- Concurrent recovery prevention.
- Mandatory post-recovery verification.
- Secure snapshot file permissions.
- Prevention of false recovery success.

## Limitations

- Negative regression scenarios used controlled simulations.
- Testing was conducted in one reference environment.
- Unattended operation of the hardened toolkit has not yet been validated.
- Independent legacy snapshot services do not necessarily share toolkit locks.
- Full database restoration and disaster recovery were not tested in this integration run.
- Filesystem race conditions and abrupt power-loss scenarios remain untested.
- Process stability does not establish uninterrupted consensus participation.

## Conclusion

The hardened recovery utility successfully passed all planned regression cases and a live integration test. The tested implementation demonstrated secure failure handling, verified snapshot recreation, and preservation of the running validator process.

Status: PASS — controlled functional and integration validation completed.
