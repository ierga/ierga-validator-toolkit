# GenVM Snapshot Utility — Functional Test

## Test Information

- Date: December 10, 2026
- Time: 19:07:15 UTC+5
- Network: GenLayer Clarke Testnet
- Validator: ierga
- Node version: v0.6.1
- GenVM version: v0.6.0-rc17
- Platform: Ubuntu 24.04 / Windows WSL2
- Utility: scripts/create-snapshot.sh

## Test Objectives

Validate the published snapshot utility against an active
GenLayer validator without replacing existing production
snapshot automation or restarting the node.

## Test Procedure

1. Download the published script from GitHub.
2. Validate Bash syntax.
3. Review the script for embedded credentials.
4. Check node health and resource availability.
5. Confirm that the existing snapshot service is inactive.
6. Create a snapshot in a separate testing directory.
7. Independently verify the SHA-256 checksum.
8. Inspect snapshot metadata.
9. Verify post-snapshot node health and synchronization.

## Test Results

| Test | Result |
|---|---|
| GitHub download | PASS |
| Bash syntax validation | PASS |
| Authentication | PASS |
| Snapshot creation | PASS |
| GZIP integrity validation | PASS |
| TAR archive validation | PASS |
| Snapshot metadata validation | PASS |
| SHA-256 checksum generation | PASS |
| Independent checksum verification | PASS |
| Restricted file permissions | PASS |
| Separate output directory | PASS |
| Node process continuity | PASS |
| Post-snapshot node health | PASS |
| Post-snapshot synchronization | PASS |

## Snapshot Metadata

| Parameter | Value |
|---|---|
| Archive | clarke-genvm-20261210-190715.tar.gz |
| Approximate size | 1.6 MiB |
| Metadata version | 1 |
| Scope | genvm |
| Cursor | 944348 |
| File permissions | 600 |
| Checksum verification | OK |

## Node Status Before and After

| Parameter | Before | After |
|---|---|---|
| Main PID | 2175 | 2175 |
| Restart counter | 3 | 3 |
| Service state | Active | Active |
| Healthy conditions | 15/15 | 15/15 |

Post-snapshot blocks behind: 0.

## Terminal Evidence

```text
=== ierga GenVM Snapshot Utility ===
Creating snapshot...
Checking archive integrity...
Generating SHA-256 checksum...
clarke-genvm-20261210-190715.tar.gz: OK

Snapshot successfully created and verified.
```

Independent checksum verification:

```text
clarke-genvm-20261210-190715.tar.gz: OK
```

Post-snapshot health:

```json
{
  "status": "healthy",
  "healthy": 15,
  "total": 15
}
```

## Conclusion

The published snapshot utility successfully created
and verified a GenVM snapshot on an active Clarke validator.

The node remained active with an unchanged process ID
and restart counter. All 15 health conditions reported
healthy after the test.

## Security

No authentication tokens, private keys, passwords,
or snapshot archives are included in this report.

## Limitations

This test validates snapshot creation and integrity
verification on one reference environment.

Restoration of this specific archive has not been tested.

Concurrent execution protection and failure recovery
require separate validation.

The test does not establish zero-downtime operation
under sustained consensus workloads.
