# Daily Snapshot Verification Utility — Functional Test

## Test Information

- Date: December 10, 2026
- Network: GenLayer Clarke Testnet
- Validator: ierga
- Node version: v0.6.1
- GenVM version: v0.6.0-rc17
- Platform: Ubuntu 24.04 / Windows WSL2
- Utility: scripts/check-daily-snapshot.sh
- Script commit: 8558b83

## Objective

Validate the daily snapshot verification utility under
normal and simulated failure conditions before integrating
it with automated snapshot recovery.

## Test Results

| Test | Expected Exit Code | Actual Exit Code | Result |
|---|---|---|---|
| Valid snapshot | 0 | 0 | PASS |
| Missing snapshot | 1 | 1 | PASS |
| Missing checksum | 1 | 1 | PASS |
| Corrupted archive | 1 | 1 | PASS |
| Invalid metadata | 1 | 1 | PASS |

Total: 5/5 planned functional tests passed.

## Test 1 — Valid Snapshot

A real GenVM snapshot created by the published snapshot
utility was used for verification.

Archive: clarke-genvm-20261210-190715.tar.gz
Approximate size: 1.6 MiB

Observed output:

```
Today's snapshot exists and is valid.
Verified archive: clarke-genvm-20261210-190715.tar.gz
No recovery required.
Exit code: 0
```

Result: PASS

## Test 2 — Missing Snapshot

An isolated empty directory was created to simulate
the absence of a daily snapshot.

Observed output:

```
No valid snapshot found for today.
Snapshot creation required.
Exit code: 1
```

Result: PASS

## Test 3 — Missing Checksum

A disposable copy of the snapshot archive was placed
in an isolated directory without its checksum file.

Observed output:

```
Checksum file missing.
No valid snapshot found for today.
Snapshot creation required.
Exit code: 1
```

Result: PASS

## Test 4 — Corrupted Archive

A disposable snapshot copy was truncated to 100 bytes
while retaining its original SHA-256 checksum file.

Observed output:

```
Snapshot integrity verification failed.
No valid snapshot found for today.
Snapshot creation required.
Exit code: 1
```

Result: PASS

## Test 5 — Invalid Metadata

A synthetic archive was created with valid GZIP and TAR
structure and a matching SHA-256 checksum.

The archive contained deliberately invalid metadata:

```json
{
  "version": 999,
  "scopes": ["invalid"]
}
```

Independent checksum verification returned OK.

The snapshot verification utility rejected the archive.

Observed output:

```
Snapshot integrity verification failed.
No valid snapshot found for today.
Snapshot creation required.
Exit code: 1
```

Result: PASS

## Security and Isolation

- All negative tests used isolated directories.
- Original snapshots were not modified.
- No validator restart was required.
- No blockchain transactions were required.
- No authentication credentials were used.
- No automatic recovery actions were triggered.

## Conclusion

The daily snapshot verification utility successfully
passed all five planned functional test scenarios.

The utility distinguishes valid daily snapshots from
missing, corrupted, incomplete, or metadata-invalid
archives in the tested scenarios.

## Limitations

- Automatic recovery integration remains untested.
- Missing dependency handling remains untested.
- Independent GZIP and TAR failure branches remain untested.
- Archive integrity does not guarantee successful restoration.
- Snapshot metadata validation currently checks version
  and scope, not the completeness of the GenVM database.
- Testing was performed on one reference environment.
