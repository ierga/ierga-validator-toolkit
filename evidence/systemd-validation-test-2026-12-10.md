# Systemd Integration Validation

## Test Information

- Date: December 10, 2026
- Project: ierga Validator Toolkit
- Network: GenLayer Clarke Testnet
- Environment: Ubuntu 24.04 LTS on WSL2
- Systemd version: 255.4
- Validation method: Isolated static analysis

## Validation Objectives

Validate the toolkit's Bash scripts, systemd service definitions, timer definitions and calendar expressions without modifying the operational validator.

## Script Validation

| Script | Result |
|---|---|
| monitor.sh | PASS |
| create-snapshot.sh | PASS |
| check-daily-snapshot.sh | PASS |
| recover-daily-snapshot.sh | PASS |
| wait-for-node.sh | PASS |
| watchdog.sh | PASS |
| create-encrypted-backup.sh | PASS |

Result: 7/7 scripts passed Bash syntax validation.

## Systemd Template Validation

| Template | Result |
|---|---|
| ierga-watchdog.service | PASS |
| ierga-watchdog.timer | PASS |
| ierga-snapshot.service | PASS |
| ierga-snapshot.timer | PASS |
| ierga-recovery.service | PASS |
| ierga-recovery.timer | PASS |
| ierga-backup.service | PASS |
| ierga-backup.timer | PASS |

Result: 8/8 templates passed isolated static validation.

## Calendar Validation

| Operation | Configured schedule | Result |
|---|---|---|
| GenVM snapshot | Daily at 03:00 | PASS |
| Snapshot recovery | Hourly from 03:15 to 23:15 | PASS |
| Encrypted backup | Daily at 04:30 | PASS |

Calendar expressions were validated using systemd-analyze calendar in the UTC+5 timezone.

## Initial Validation

The initial static validation returned exit code 1 because the expected installation directory under /opt/ierga-validator-toolkit was not populated.

Temporary copies of the templates were prepared with executable paths pointing to the existing toolkit test directory.

## Final Validation

Command: systemd-analyze verify

Exit code: 0

All eight adapted systemd templates passed static validation.

## Operational Validator Protection

| Parameter | Before | After |
|---|---|---|
| Main PID | 2175 | 2175 |
| Restart counter | 3 | 3 |
| Active state | active | active |
| Substate | running | running |

No validator restart, service replacement or timer activation was performed.

## Limitations

- Static validation does not establish successful scheduled runtime execution.
- Production installation paths remain untested.
- Filesystem sandbox permissions require runtime validation.
- Coordination with existing snapshot automation requires additional review.
- The toolkit remains experimental.
- WSL2 validation does not establish official production support.

## Conclusion

All seven toolkit scripts passed Bash syntax validation, and all eight adapted systemd templates passed isolated static validation without an observed interruption to the running validator process.

Overall isolated static validation result: PASS.
