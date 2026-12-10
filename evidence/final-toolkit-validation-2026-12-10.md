# Final Hardened Toolkit Validation

## Overview

- Project: ierga Validator Toolkit
- Validation date: December 10, 2026
- Network: GenLayer Clarke Testnet
- Environment: Ubuntu 24.04 / WSL2
- Systemd version: 255.4-1ubuntu8.19
- Result: PASS

## Hardened Script Validation

All seven toolkit utilities passed final executable, shebang, Bash syntax and file permission checks.

| Utility | Result |
|---|---|
| create-snapshot.sh | PASS |
| check-daily-snapshot.sh | PASS |
| recover-daily-snapshot.sh | PASS |
| monitor.sh | PASS |
| watchdog.sh | PASS |
| create-encrypted-backup.sh | PASS |
| wait-for-node.sh | PASS |

All seven scripts were executable with permission mode 700 in the isolated validation environment.

## SHA-256 Integrity Fingerprints

```text
566961b21e20659ec90fd711a4bd8fcf1ed1caea818424d4f44d028fefc2b1f4  create-snapshot.sh
4d15e65a920c44f4bbf7222f7ca9016674f738c6b97cc05aa8d8db0fdd86d848  check-daily-snapshot.sh
2d2af2044902261b3603e5bbb0e66ff307762ebca3685a6f5e942fe486530a35  recover-daily-snapshot.sh
e0acbb61209f2e2ca6a66e82aae122f4253b73de216fa1cda73d4c75087b0dd8  monitor.sh
11f6b74d104a06577809af49a65ba189d3f5527fe135a606ad8d43cee9f452c1  watchdog.sh
79a3f9e27c065fe29024011fd2b035effcb438cb777bf58a8552d3308b2fce39  create-encrypted-backup.sh
ed1e5c46bf6e70a876f3cdf197bf22ca4bff8f7b2bd1d468daf3aee4e25c4752  wait-for-node.sh
```

## Systemd Integration Validation

All eight systemd templates were copied into an isolated validation environment. Execution paths were adjusted to reference the validated local copies of the hardened scripts.

The original repository templates and active validator services were not modified during this test.

| Systemd unit | Result |
|---|---|
| ierga-backup.service | PASS |
| ierga-backup.timer | PASS |
| ierga-recovery.service | PASS |
| ierga-recovery.timer | PASS |
| ierga-snapshot.service | PASS |
| ierga-snapshot.timer | PASS |
| ierga-watchdog.service | PASS |
| ierga-watchdog.timer | PASS |

Systemd verification command:

```bash
systemd-analyze verify *.service *.timer
```

Result:

```text
Systemd verification exit code: 0
SYSTEMD STATIC VALIDATION: PASS
```

## Scheduling Validation

| Operation | Schedule |
|---|---|
| Daily GenVM snapshot | 03:00 |
| Snapshot recovery | Hourly from 03:15 through 23:15, plus boot-triggered check |
| Encrypted recovery backup | 04:30 |
| Validator watchdog | Five-minute activation interval, with initial boot trigger |

All calendar expressions were successfully validated using systemd-analyze calendar.

## Live Validator Health

```json
{
  "status": "healthy",
  "total_conditions": 15,
  "healthy_conditions": 15
}
```

Validator service status:

```text
MainPID=2175
NRestarts=3
ActiveState=active
SubState=running
```

The validator process remained unchanged throughout final validation.

## Production Isolation

Existing production snapshot and recovery timers remained active.

No toolkit timers were enabled or started during final static validation.

No validator restart was performed.

No production configuration was modified.

## Validation Limitations

- Systemd verification establishes static configuration compatibility, not complete runtime sandbox compatibility.
- The hardened toolkit timers have not been activated in production.
- Full validator disaster recovery on an independent host remains unverified.
- WSL2 deployment remains experimental.
- Security regression testing is not equivalent to an independent security audit.
- Successful node health checks do not establish successful consensus participation or reward eligibility.

## Conclusion

All seven hardened utilities and eight systemd templates passed their respective final validation checks.

The toolkit is ready to proceed to installation documentation and experimental release preparation.
