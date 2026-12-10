# Snapshot Security Hardening and Regression Validation

## Overview

- Project: ierga Validator Toolkit
- Network: GenLayer Clarke Testnet
- Date: December 10, 2026
- Environment: Ubuntu 24.04 LTS / WSL2
- Node version: v0.6.1
- Utility: scripts/create-snapshot.sh
- Tested revision: 52226b4
- Validation result: 7/7 tests passed

## Security Improvements

The hardened snapshot utility introduces:

- Local operations endpoint enforcement.
- Disabled shell tracing before credential handling.
- Disabled automatic curl configuration loading.
- Explicit proxy bypass for local API requests.
- Snapshot token format validation.
- Concurrent execution protection using flock.
- Restricted file creation permissions.
- Temporary archive and checksum handling.
- Non-overwriting archive publication.
- Cleanup and rollback following controlled failures.
- Independent SHA-256 checksum verification.

## Regression Test Results

| ID | Test | Expected result | Status |
|---|---|---|---|
| 01 | Remote endpoint rejection | Request prevented | PASS |
| 02 | Missing snapshot token | Request prevented | PASS |
| 03 | Invalid snapshot token | Request prevented | PASS |
| 04 | Concurrent snapshot execution | Lock contention detected | PASS |
| 05 | Simulated transfer failure | Temporary files removed | PASS |
| 06 | Checksum publication failure | Published archive rolled back | PASS |
| 07 | Live snapshot creation | Valid archive and checksum generated | PASS |

## Live Snapshot Validation

- Timestamp: December 10, 2026, 20:25 UTC+5
- Archive: clarke-genvm-20261210-202519.tar.gz
- Archive size: approximately 1.9 MiB
- Metadata version: 1
- Snapshot scope: genvm
- Creation exit code: 0
- Independent SHA-256 verification: PASS
- Gzip integrity verification: PASS
- Tar archive verification: PASS
- Daily snapshot verification: PASS
- Archive permissions: 0600
- Checksum permissions: 0600

## Validator Stability

| Metric | Result |
|---|---|
| Validator process ID | 2175 |
| Restart counter | 3, unchanged |
| Additional restarts during tests | 0 observed |
| Service state | Active / running |
| Pre-snapshot synchronization lag | 0 blocks |
| Post-snapshot health conditions | 15/15 healthy |

No validator restart or production snapshot replacement was performed during regression testing.

## Tested Script SHA-256

```text
566961b21e20659ec90fd711a4bd8fcf1ed1caea818424d4f44d028fefc2b1f4
```

## Limitations

- Negative regression tests used simulated commands and synthetic credentials.
- Live snapshot creation was validated in a separate test directory.
- Full disaster recovery from the newly generated snapshot has not been tested.
- Abrupt power loss and SIGKILL cleanup have not been validated.
- Archive and checksum publication are separate filesystem operations, not a single atomic transaction.
- Snapshot locking coordinates cooperating toolkit processes using the same directory.
- Coordination with existing production snapshot automation remains unverified.
- Testing was performed in a single experimental WSL2 environment.
- Uninterrupted consensus participation is not established by these tests.

## Conclusion

All seven regression tests passed. The hardened snapshot utility demonstrated successful live snapshot creation, archive integrity verification, unsafe configuration rejection, concurrent execution protection, and controlled failure cleanup without an observed validator restart.

The results support further integration testing before unattended production deployment.
