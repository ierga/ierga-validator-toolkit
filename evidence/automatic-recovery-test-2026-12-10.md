# Automatic Snapshot Recovery Utility — Functional Test

## Test Information

- Date: December 10, 2026
- Network: GenLayer Clarke Testnet
- Validator: ierga
- Node version: v0.6.1
- GenVM version: v0.6.0-rc17
- Platform: Ubuntu 24.04 / Windows WSL2
- Utility: scripts/recover-daily-snapshot.sh
- Script commit: 0246b25

## Objective

Validate automatic daily snapshot recovery, including
successful snapshot recreation, concurrent execution
protection, readiness checks and failure handling.

## Test Results

| Test | Expected Exit | Actual Exit | Result |
|---|---|---|---|
| Valid snapshot | 0 | 0 | PASS |
| Missing snapshot recovery | 0 | 0 | PASS |
| Missing companion script | 2 | 2 | PASS |
| Concurrent recovery protection | 3 | 3 | PASS |
| Unhealthy node response | 4 | 4 | PASS |
| Snapshot creation failure | 5 | 5 | PASS |
| Post-recovery verification failure | 6 | 6 | PASS |

Total: 7/7 planned functional tests passed.

## Test 1 — Valid Snapshot

An existing valid daily snapshot was detected.

Observed output:

```text
Today's snapshot exists and is valid.
No recovery required.
Recovery not required.
Exit code: 0
```

No additional snapshot creation was required.

Result: PASS

## Test 2 — Successful Automatic Recovery

An isolated empty directory was used to simulate
a missing daily snapshot.

The recovery utility checked the live validator,
created a real GenVM snapshot and verified its integrity.

Recovered archive:

clarke-genvm-20261210-192026.tar.gz

- Creation time: 19:20:26 UTC+5
- Approximate size: 1.6 MiB
- File permissions: 600
- Independent SHA-256 verification: OK

Observed output:

```text
Valid daily snapshot unavailable.
Checking node readiness...
Node health check passed.
Starting snapshot recovery...
Snapshot successfully created and verified.
Verifying recovered snapshot...
Today's snapshot exists and is valid.
Automatic snapshot recovery completed successfully.
Exit code: 0
```

Result: PASS

## Post-Recovery Validator Status

| Parameter | Before | After |
|---|---|---|
| Main PID | 2175 | 2175 |
| Restart counter | 3 | 3 |
| Service state | Active | Active |
| Healthy conditions | 15/15 | 15/15 |

Post-recovery blocks behind: 0.

Independent checksum verification:

```text
clarke-genvm-20261210-192026.tar.gz: OK
```

## Test 3 — Dependency Failure

The recovery utility was copied into an isolated
directory without its required companion scripts.

Observed output:

```text
Required script unavailable
Exit code: 2
```

Result: PASS

## Test 4 — Concurrent Recovery Protection

A recovery lock was manually acquired before
executing the recovery utility.

Observed output:

```text
Simulated recovery lock acquired.
Another recovery process is running.
Exit code: 3
Simulated recovery lock released.
```

Result: PASS

## Test 5 — Node Readiness Failure

A temporary mock curl command returned an unhealthy
node response without interrupting the real validator.

Observed output:

```text
Checking node readiness...
Node is not ready. Recovery aborted.
Exit code: 4
```

Result: PASS

## Test 6 — Snapshot Creation Failure

A simulated healthy response and an empty
authentication token were supplied.

Observed output:

```text
Node health check passed.
Starting snapshot recovery...
ERROR: Expected a 64-character hexadecimal token.
Snapshot creation failed.
Exit code: 5
```

No completed or partial snapshot archive remained.
Only the expected empty lock files were present.

Result: PASS

## Test 7 — Post-Recovery Verification Failure

A temporary mock creation script reported success
without producing a snapshot archive.

Observed output:

```text
Node health check passed.
Starting snapshot recovery...
Simulated snapshot creation success.
Verifying recovered snapshot...
No valid snapshot found for today.
Snapshot creation required.
Post-recovery verification failed.
Exit code: 6
```

The test was executed twice with identical results.

Result: PASS

## Security and Test Isolation

- Negative tests used isolated temporary directories.
- Existing snapshots were not modified.
- No validator restart was required.
- No blockchain transactions were required.
- Mock commands did not replace system binaries.
- Real authentication credentials were not used
  during simulated failure tests.
- No credentials or snapshot archives are published.

## Conclusion

The automatic snapshot recovery utility passed
all seven planned functional test scenarios.

Successful snapshot recreation was demonstrated
against an active Clarke validator.

Post-recovery checks confirmed an unchanged
process ID and restart counter, 15/15 healthy
conditions and zero blocks behind.

## Limitations

- Unattended toolkit recovery has not been validated.
- The recovery lock does not coordinate with
  independent snapshot services.
- Some filesystem errors may be classified as
  missing or invalid snapshots.
- Missing system binaries require separate testing.
- Network timeouts and server-side snapshot failures
  require separate testing.
- Restoration of the recovered archive is untested.
- Failure tests include simulated conditions.
- Testing was performed on one reference environment.
- Zero-downtime operation under sustained consensus
  workloads has not been established.
