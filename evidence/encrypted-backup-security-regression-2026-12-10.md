# Hardened Encrypted Backup — Security Regression Evidence

## Overview

- Project: ierga Validator Toolkit
- Network: GenLayer Clarke Testnet
- Validation date: 2026-12-10
- Environment: Ubuntu 24.04 LTS on WSL2
- Execution user: genlayer
- Utility: scripts/create-encrypted-backup.sh
- Implementation commit: bdbd238
- Encryption utility: age v1.1.1
- Archive utility: GNU tar v1.35
- Testing scope: isolated synthetic data and temporary encryption identities

## Script Integrity

Original SHA-256:

`0fb1ac7f6c5c316d16518809300b0bdba4675e393b05f42f76365306dc51f6e3`

Hardened SHA-256:

`79a3f9e27c065fe29024011fd2b035effcb438cb777bf58a8552d3308b2fce39`

- Shebang validation: PASS
- Bash syntax validation: PASS
- Script permissions: 700
- Restrictive umask: 077

## Security Improvements

- Native age public recipient format restriction.
- Configuration file ownership and permission validation.
- Symbolic link rejection for configuration files and selected source entries.
- Manifest traversal and command option injection protection.
- Duplicate manifest entry rejection.
- Source and destination overlap prevention.
- Private backup directory enforcement.
- Lock file ownership, permissions and hard-link validation.
- Non-truncating lock file opening.
- Concurrent execution protection.
- External TAR_OPTIONS and GZIP environment removal.
- Direct streaming encryption without an intermediate plaintext archive.
- SHA-256 checksum format validation.
- Non-overwriting archive and checksum publication.
- Temporary file cleanup and failed publication rollback.

## 1. Security Regression Tests

| Test | Expected exit | Actual exit | Result |
|---|---:|---:|---|
| Missing recipient | 2 | 2 | PASS |
| Recipient symbolic link | 2 | 2 | PASS |
| Manifest symbolic link | 2 | 2 | PASS |
| Unsafe configuration permissions | 2 | 2 | PASS |
| Invalid recipient format | 2 | 2 | PASS |
| No configured recipients | 2 | 2 | PASS |
| Absolute manifest path | 2 | 2 | PASS |
| Parent traversal | 2 | 2 | PASS |
| Option injection | 2 | 2 | PASS |
| Duplicate manifest entry | 2 | 2 | PASS |
| Missing source | 2 | 2 | PASS |
| Source entry symbolic link | 2 | 2 | PASS |
| Destination symbolic link | 2 | 2 | PASS |
| Unsafe destination permissions | 2 | 2 | PASS |
| Destination overlap | 2 | 2 | PASS |

Result: 15/15 PASS.

Mock invocation markers confirmed that archive creation and encryption were prevented in all scenarios.

## 2. Locking and Concurrency Regression

| Test | Expected exit | Actual exit | Result |
|---|---:|---:|---|
| Concurrent backup execution | 3 | 3 | PASS |
| Symbolic link lock | 2 | 2 | PASS |
| Directory lock | 2 | 2 | PASS |
| Hard-linked lock | 2 | 2 | PASS |
| Unsafe lock permissions | 2 | 2 | PASS |
| Simulated flock failure | 2 | 2 | PASS |

Result: 6/6 PASS.

Additional assertions:

- Sentinel file integrity preserved.
- Archive and encryption invocation prevented.
- No unexpected backup artifacts.
- Simulated flock failure confirmed.

## 3. Failure Handling and Publication Rollback

| Test | Expected exit | Actual exit | Result |
|---|---:|---:|---|
| Tar failure | 4 | 4 | PASS |
| Encryption failure | 4 | 4 | PASS |
| Empty encrypted archive | 4 | 4 | PASS |
| Checksum generation failure | 5 | 5 | PASS |
| Invalid checksum format | 5 | 5 | PASS |
| Archive publication failure | 5 | 5 | PASS |
| Checksum publication failure | 5 | 5 | PASS |
| Final verification failure | 5 | 5 | PASS |

Result: 8/8 PASS.

All injected failures were confirmed. No incomplete archive, checksum or partial file remained. The persistent backup lock was permitted.

During simulated encryption failure, tar reported child status 141, consistent with early termination of the downstream encryption process. The utility returned the expected failure code and completed cleanup.

## 4. Real Encryption and Decryption Integration

| Test | Result |
|---|---|
| Real age encryption | PASS |
| Independent SHA-256 verification | PASS |
| Restrictive file permissions | PASS |
| Decryption and archive validation | PASS |
| Isolated byte-for-byte restoration | PASS |
| Incorrect identity rejection | PASS |
| Temporary file cleanup | PASS |

Result: 7/7 PASS.

### Verified Archive

- Filename: genlayer-recovery-20261210-210502.tar.gz.age
- Creation time: 2026-12-10 21:05:02 local time (UTC+5)
- Encrypted archive size: 445 bytes
- Checksum file size: 111 bytes
- Archive permissions: 600
- Checksum permissions: 600
- Lock permissions: 600
- Output directory permissions: 700
- Independent SHA-256 verification: PASS
- Gzip integrity validation after decryption: PASS
- Tar archive inventory validation: PASS

### Restored Synthetic Files

- config/node.yaml
- config/test-secret.txt

Both restored files matched their original contents byte-for-byte. Recursive directory comparison also passed.

Decryption with an unrelated temporary identity failed with exit code 1 and the expected diagnostic:

`no identity matched any of the recipients`

No partial files remained.

## 5. Archive Collision Protection

| Test | Expected exit | Actual exit | Result |
|---|---:|---:|---|
| Existing archive | 4 | 4 | PASS |
| Existing checksum | 4 | 4 | PASS |
| Dangling archive symbolic link | 4 | 4 | PASS |
| Dangling checksum symbolic link | 4 | 4 | PASS |

Result: 4/4 PASS.

A simulated timestamp provided deterministic filename collisions. All existing artifacts were preserved, and no archive creation or encryption was invoked.

## 6. Validation Summary

| Category | Passed | Total |
|---|---:|---:|
| Security regression | 15 | 15 |
| Locking and concurrency | 6 | 6 |
| Failure handling and rollback | 8 | 8 |
| Encryption and restoration integration | 7 | 7 |
| Archive collision protection | 4 | 4 |
| **Total** | **40** | **40** |

Overall result: PASS for all defined scenarios.

## 7. Validator Stability

| Parameter | Before | After |
|---|---|---|
| MainPID | 2175 | 2175 |
| NRestarts | 3 | 3 |
| ActiveState | active | active |
| SubState | running | running |

No production validator restart was performed during testing. The observed service PID and restart counter remained unchanged.

## 8. Exit Code Reference

| Exit code | Meaning |
|---|---|
| 0 | Encrypted backup successfully created |
| 2 | Configuration, dependency or lock processing error |
| 3 | Concurrent backup lock contention |
| 4 | Archive creation, encryption or filename collision failure |
| 5 | Checksum or publication failure |

Unexpected operating-system or command failures may produce other exit codes.

## 9. Known Limitations

- Validation was performed using synthetic data, not production validator credentials.
- Successful synthetic restoration does not establish full validator disaster recovery.
- The implementation does not guarantee protection against concurrent malicious filesystem path replacement.
- Ancestor directory symbolic links and recursive source contents are not comprehensively validated.
- Native age recipient format checks do not independently validate the cryptographic recipient checksum; age performs recipient validation during encryption.
- Archive and checksum publication are separate filesystem operations, not an atomic transaction.
- Abrupt power loss, SIGKILL, storage failure and filesystem durability were not tested.
- SHA-256 verification alone does not establish authenticity or recoverability.
- The lock coordinates cooperating instances of this utility, not unrelated backup processes.
- Native age recipients and mode-700 output directories are deliberate compatibility restrictions.
- Systemd runtime sandbox compatibility requires separate validation.
- These results are not a comprehensive security audit or official GenLayer certification.

## Conclusion

The hardened encrypted backup utility passed all 40 defined security, concurrency, failure-handling, encryption, restoration and collision-protection tests.

The utility demonstrated successful encrypted backup creation and byte-for-byte restoration of isolated synthetic data while preserving the observed running state of the GenLayer Clarke validator.

Status: validated for the defined experimental test scope.
