# Encrypted Recovery Backup — Validation Report

## 1. Overview

- Project: ierga Validator Toolkit
- Component: `scripts/create-encrypted-backup.sh`
- Test date: December 10, 2026
- Network: GenLayer Clarke Testnet
- Environment: Ubuntu 24.04 / Windows 10 / WSL2
- Encryption utility: age v1.1.1
- Integrity algorithm: SHA-256
- Tested script commit: `4fbe52e`

## 2. Objective

Validate secure, recipient-based encrypted backup creation, archive integrity, restoration, input validation, concurrent execution protection and compatibility with Windows-mounted storage without interrupting the running validator.

## 3. Functional Test Results

| Test | Expected behavior | Result |
|---|---|---|
| Encrypted backup creation | Archive and checksum generated | PASS |
| Decryption and restoration | Restored files match original files | PASS |
| Unauthorized identity | Decryption rejected | PASS |
| Corrupted archive | Checksum and decryption failure | PASS |
| Missing required source | Exit code 2 | PASS |
| Invalid encryption recipient | Exit code 4 and temporary file cleanup | PASS |
| Concurrent backup execution | Exit code 3 | PASS |
| Unsafe manifest entries | Exit code 2 | PASS |
| Windows D: drive compatibility | Successful creation, verification and restoration | PASS |

**Overall result: 9/9 functional test categories passed.**

## 4. Manifest Security Validation

| Security scenario | Result |
|---|---|
| Absolute path rejection | PASS |
| Parent directory traversal rejection | PASS |
| Command-option-like entry rejection | PASS |
| External symbolic link rejection | PASS |
| Backup destination overlap rejection | PASS |

All five tested scenarios returned exit code 2 without generating backup files.

## 5. Encryption and Integrity Validation

The utility successfully encrypted synthetic configuration files, environment files and simulated credentials using age recipient-based encryption.

Independent verification confirmed:

- SHA-256 checksum validity.
- Successful decryption using the matching test identity.
- Rejection of an unrelated encryption identity.
- Detection of a deliberately truncated encrypted archive.
- Exact content matching between original and restored files.
- Cleanup of incomplete backup files following an invalid-recipient failure.

No production credentials were used in these functional tests.

## 6. Windows Storage Compatibility

Encrypted backup creation was successfully tested on a Windows D: drive mounted through WSL2.

The test confirmed:

- Encrypted archive creation.
- Hard-link-based archive publication.
- SHA-256 checksum generation and verification.
- Successful decryption.
- Complete restored-content comparison.

Available destination storage: 456 GiB, as reported by `df -h`.

## 7. Validator Operational Status

Final inspection: December 10, 2026, 20:01:59 UTC+5.

| Parameter | Observed value |
|---|---|
| Service state | Active / running |
| Main process ID | 2175 |
| Restart counter | 3 |
| Additional observed restarts | 0 |
| Healthy conditions | 15/15 |
| Chain synchronization lag | 6 blocks |
| Service memory usage | Approximately 941 MiB |
| Peak service memory | Approximately 1.98 GiB |
| Available system memory | 3.7 GiB |
| Swap usage | 112 KiB |
| WSL uptime | 1 day, 11 hours, 32 minutes |

The final synchronization lag exceeded the toolkit's default two-block threshold. All reported node health conditions remained healthy. A causal relationship between backup testing and synchronization lag was not established.

## 8. Tested Script SHA-256

```text
0fb1ac7f6c5c316d16518809300b0bdba4675e393b05f42f76365306dc51f6e3
```

The script checksum remained unchanged throughout testing.

## 9. Security Design

The utility implements:

- Explicit manifest-based source selection.
- Recipient-based age encryption.
- Streaming archive encryption without an intermediate plaintext archive.
- SHA-256 integrity verification.
- Concurrent execution protection using flock.
- Temporary file cleanup.
- Non-overwriting archive publication using hard links.
- Validation of selected source paths.
- Restrictive default Linux file creation permissions.
- Separation of encryption recipients from decryption identities.

## 10. Limitations

- Functional backup and restoration tests used synthetic data.
- Full validator disaster recovery using this utility has not been tested.
- Unattended scheduled execution has not yet been validated.
- Windows-mounted storage displayed permissive Linux permission bits despite umask 077. Windows ACLs require separate verification.
- Backup consistency during concurrent modification of source files is not guaranteed.
- Filesystem race conditions, disk exhaustion, abrupt power loss and all possible publication failures have not been exhaustively tested.
- Manifest validation assumes trusted local configuration and does not constitute a comprehensive filesystem security boundary.
- SHA-256 sidecars detect corruption but do not independently authenticate the backup's origin.
- Backups stored on the same physical drive do not protect against physical drive failure.
- Sustained consensus performance and uninterrupted network availability were not established by these tests.

## 11. Conclusion

The encrypted recovery backup utility passed all nine planned functional test categories, including five manifest security scenarios and Windows-mounted storage compatibility.

The validator remained active with an unchanged process ID and restart counter at all recorded test checkpoints.

The component is functionally validated in the tested experimental environment. Additional security hardening and disaster recovery testing are required before production deployment.

---

**Project:** ierga Validator Toolkit

**License:** MIT
