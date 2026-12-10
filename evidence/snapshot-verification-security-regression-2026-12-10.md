# Hardened Snapshot Verification — Security Regression Evidence

## Overview

- Project: ierga Validator Toolkit
- Network: GenLayer Clarke Testnet
- Validation date: 2026-12-10
- Environment: Ubuntu 24.04 LTS / Windows WSL2
- Component: `scripts/check-daily-snapshot.sh`
- Implementation commit: `46a2eef`
- Validation status: PASS

## Implementation Improvements

The hardened snapshot verification utility introduces:

- Explicit operational error classification.
- Snapshot directory accessibility checks.
- Snapshot and checksum file type validation.
- Symbolic link rejection for snapshot directories, archives and checksum files.
- Explicit checksum calculation error handling.
- Explicit checksum reading error handling.
- SHA-256 integrity verification.
- Gzip and tar archive validation.
- GenVM snapshot metadata validation.

## Exit Code Specification

| Exit code | Meaning |
|---|---|
| 0 | Valid daily snapshot available |
| 1 | No valid daily snapshot available |
| 2 | Verification or operational error |

This distinction allows recovery automation to differentiate missing or invalid snapshots from detected operational errors.

## Functional Regression Tests

| Test | Expected | Actual | Result |
|---|---:|---:|---|
| Valid snapshot | 0 | 0 | PASS |
| Missing snapshot directory | 1 | 1 | PASS |
| Empty snapshot directory | 1 | 1 | PASS |
| Missing checksum | 1 | 1 | PASS |
| Corrupted snapshot | 1 | 1 | PASS |

Result: 5/5 passed.

## Filesystem Security Tests

| Test | Expected | Actual | Result |
|---|---:|---:|---|
| Regular file instead of directory | 2 | 2 | PASS |
| Inaccessible directory | 2 | 2 | PASS |
| Symbolic link directory | 2 | 2 | PASS |
| Symbolic link archive | 2 | 2 | PASS |
| Symbolic link checksum | 2 | 2 | PASS |

Result: 5/5 passed.

## Operational Error Tests

| Test | Expected | Actual | Result |
|---|---:|---:|---|
| Simulated checksum calculation failure | 2 | 2 | PASS |
| Simulated checksum reading failure | 2 | 2 | PASS |

Result: 2/2 passed.

Both simulated command failures were independently confirmed through test markers.

## Archive Integrity

The test archive remained intact following operational error testing.

Independent SHA-256 verification:

`clarke-genvm-20261210-202519.tar.gz: OK`

## Tested Script SHA-256

`4d15e65a920c44f4bbf7222f7ca9016674f738c6b97cc05aa8d8db0fdd86d848`

## Validator Stability

| Parameter | Before testing | After testing |
|---|---|---|
| Main PID | 2175 | 2175 |
| Restart count | 3 | 3 |
| Active state | active | active |
| Substate | running | running |

No validator restart was observed during regression testing.

All tests were conducted using isolated test directories and copies of previously verified snapshots.

## Validation Summary

| Category | Passed | Total |
|---|---:|---:|
| Functional regression | 5 | 5 |
| Filesystem security | 5 | 5 |
| Operational error handling | 2 | 2 |
| Total | 12 | 12 |

Success rate: 100% of executed tests.

## Known Limitations

- Operational command failures were simulated.
- Comprehensive physical storage failure handling remains unverified.
- Concurrent filesystem modifications and race conditions remain untested.
- Symbolic link checks do not establish protection against all parent-directory traversal or concurrent path replacement scenarios.
- Some gzip, tar and metadata processing failures may still be classified as invalid snapshots rather than operational errors.
- Independent regression testing of malformed metadata remains pending for this version.
- Full disaster recovery and unattended integration of the hardened toolkit remain unverified.
- Validation was conducted in a single Ubuntu/WSL2 environment.

## Conclusion

The hardened snapshot verification utility successfully passed all twelve executed regression tests, demonstrating improved filesystem validation, checksum error classification and safer decision-making for automatic snapshot recovery.

The running GenLayer validator retained its existing process ID and restart count throughout testing.
