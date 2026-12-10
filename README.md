# ierga Validator Toolkit

![License](https://img.shields.io/badge/License-MIT-green.svg)
![Network](https://img.shields.io/badge/GenLayer-Clarke-blue)
![Platform](https://img.shields.io/badge/Platform-Ubuntu%2024.04-orange)
![WSL2](https://img.shields.io/badge/WSL2-Experimental-yellow)
![Status](https://img.shields.io/badge/Status-Experimental-yellow)

An open-source operational toolkit for GenLayer validators, designed to improve monitoring, operational reliability, snapshot management, automated recovery and encrypted backups.

Developed and tested by **ierga** on the GenLayer Clarke testnet.

## Overview

Running a validator requires more than deploying a node. Operators must continuously monitor node health, maintain synchronization, protect sensitive configuration, verify backups and prepare for operational failures.

The ierga Validator Toolkit provides reusable Bash utilities, systemd automation templates, configuration examples and documented validation evidence to address these requirements.

## Core Features

- Validator health monitoring
- Read-only operational watchdog
- Chain synchronization validation
- Node readiness checks with configurable retries
- Automated GenVM snapshot creation
- SHA-256 snapshot integrity verification
- Automatic missing-snapshot recovery
- Age-encrypted recovery backups
- Concurrent execution protection
- Temporary file cleanup and failure rollback
- Local operations endpoint enforcement
- Proxy and curl configuration bypass
- Configurable systemd services and timers
- Documented security and functional regression tests

## Architecture

```mermaid
flowchart TD
    A[GenLayer Validator Node] --> B[Local Operations API]
    B --> C[Health Endpoint]
    B --> D[Metrics Endpoint]

    C --> E[Monitoring Utility]
    D --> E

    C --> F[Watchdog]
    D --> F

    C --> G[Node Readiness]
    D --> G

    H[Systemd Snapshot Timer] --> G
    G --> I[Snapshot Creation]
    I --> J[GenVM Snapshot Archive]
    I --> K[SHA-256 Checksum]

    L[Systemd Recovery Timer] --> M[Snapshot Verification]
    J --> M
    K --> M

    M --> N{Valid Daily Snapshot?}
    N -->|Yes| O[No Recovery Required]
    N -->|No Valid Snapshot| P[Recovery Utility]
    P --> I

    Q[Backup Timer] --> R[Encrypted Backup Utility]
    S[Selected Configuration Files] --> R
    T[Public Age Recipient] --> R
    R --> U[Encrypted Recovery Archive]
    R --> V[SHA-256 Checksum]
    U --> W[Separate Backup Storage]
```

## Toolkit Components

| Utility | Purpose |
|---|---|
| `monitor.sh` | Validator health, metrics and system diagnostics |
| `watchdog.sh` | Report-only operational health assessment |
| `wait-for-node.sh` | Readiness and synchronization validation |
| `create-snapshot.sh` | Validated GenVM snapshot creation |
| `check-daily-snapshot.sh` | Daily snapshot integrity verification |
| `recover-daily-snapshot.sh` | Automatic missing or invalid snapshot recovery |
| `create-encrypted-backup.sh` | Encrypted configuration and recovery backups |

## Automation

The toolkit includes four systemd services and four corresponding timers.

| Component | Default Schedule |
|---|---|
| Snapshot creation | Daily at 03:00 |
| Snapshot recovery | Hourly from 03:15 through 23:15, plus boot trigger |
| Encrypted backup | Daily at 04:30 |
| Watchdog | Every five minutes, following initial boot trigger |

Schedules use the host's configured time zone.

The watchdog is report-only and does not automatically restart the validator.

Existing automation must be reviewed before enabling toolkit timers to avoid duplicate execution.

## Repository Structure

```text
ierga-validator-toolkit/
├── docs/
│   └── INSTALLATION.md
├── examples/
│   ├── age-recipient.example
│   ├── backup-manifest.example
│   └── toolkit.env.example
├── scripts/
│   ├── monitor.sh
│   ├── watchdog.sh
│   ├── wait-for-node.sh
│   ├── create-snapshot.sh
│   ├── check-daily-snapshot.sh
│   ├── recover-daily-snapshot.sh
│   └── create-encrypted-backup.sh
├── systemd/
│   ├── ierga-snapshot.service
│   ├── ierga-snapshot.timer
│   ├── ierga-recovery.service
│   ├── ierga-recovery.timer
│   ├── ierga-watchdog.service
│   ├── ierga-watchdog.timer
│   ├── ierga-backup.service
│   └── ierga-backup.timer
├── evidence/
├── .gitignore
├── LICENSE
└── README.md
```

## Installation

See the comprehensive installation and configuration guide:

[Installation Guide](docs/INSTALLATION.md)

Configuration examples:

- [Toolkit Environment](examples/toolkit.env.example)
- [Backup Manifest](examples/backup-manifest.example)
- [Encryption Recipients](examples/age-recipient.example)

The toolkit assumes an existing GenLayer validator installation.

Review all paths, permissions, dependencies and systemd settings before deployment.

## Security Design

The toolkit incorporates defensive measures including:

- Restricted file permissions
- Local-only operations API access
- Explicit dependency validation
- Input and configuration validation
- Advisory execution locks
- Snapshot checksum verification
- Archive metadata validation
- Temporary file cleanup
- Non-overwriting archive publication
- Encrypted backup creation using native age recipients
- Selected symbolic-link and unsafe-path rejection
- Failure-specific exit codes

Sensitive credentials, private keys, production configuration and recovery archives must never be committed to this repository.

Private backup decryption identities should be stored securely outside the validator environment.

These measures reduce operational risks but do not constitute a comprehensive security audit.

## Validation and Testing

The toolkit was tested using synthetic fixtures, controlled failure injection, isolated restoration and live validator integration.

| Component | Validation Status |
|---|---|
| Snapshot creation | Passed |
| Snapshot integrity verification | Passed |
| Automatic snapshot recovery | Passed |
| Monitoring utility | Passed |
| Operational watchdog | Passed |
| Encrypted backup utility | Passed |
| Node readiness utility | Passed |
| Bash syntax validation | 7/7 passed |
| Systemd static validation | 8 units validated |
| Calendar schedule validation | Passed |
| Synthetic encrypted backup restoration | Passed |
| Incorrect decryption identity rejection | Passed |
| Live validator integration | Passed |

During final validation on December 10, 2026:

- Validator service remained active and running.
- All 15 reported node health conditions were healthy.
- Validator process ID remained unchanged.
- Validator restart counter remained unchanged.
- Existing production automation was preserved.
- No duplicate toolkit timers were activated.

Systemd validation was performed using isolated copies of the templates with adjusted executable paths. It does not establish full runtime sandbox compatibility.

## Validation Evidence

Detailed validation records are available in the [evidence directory](evidence/).

Key reports:

- [Final Toolkit Validation](evidence/final-toolkit-validation-2026-12-10.md)
- [Snapshot Security Regression](evidence/snapshot-security-regression-2026-12-10.md)
- [Snapshot Verification Regression](evidence/snapshot-verification-security-regression-2026-12-10.md)
- [Hardened Recovery Validation](evidence/hardened-recovery-test-2026-12-10.md)
- [Monitoring Security Regression](evidence/monitor-security-regression-2026-12-10.md)
- [Encrypted Backup Security Regression](evidence/encrypted-backup-security-regression-2026-12-10.md)
- [Readiness Security Regression](evidence/readiness-security-regression-2026-12-10.md)

## Reference Environment

| Component | Reference Version |
|---|---|
| Network | GenLayer Clarke Testnet |
| GenLayer Node | v0.6.1 |
| GenVM | v0.6.0-rc17 |
| Operating System | Ubuntu 24.04 LTS |
| Host Environment | Windows 10 / WSL2 |
| Systemd | 255 |
| Age | 1.1.1 |
| GNU Tar | 1.35 |

WSL2 support is experimental. Native Linux deployment and other node versions require independent validation.

## Known Limitations

- Full validator disaster recovery has not been demonstrated.
- Encrypted backup restoration was validated using synthetic configuration data.
- Snapshot verification does not guarantee complete validator restoration.
- Health checks assess reported conditions rather than independently proving consensus participation.
- Synchronization thresholds are configurable toolkit policies.
- Archive and checksum publication is not a single atomic transaction.
- Advisory locks do not protect against every external process or filesystem race.
- Systemd runtime sandbox compatibility requires deployment-specific testing.
- WSL2 operation depends on host availability and configuration.
- The toolkit has not undergone an independent security audit.
- Successful operation does not guarantee validator rewards or contribution eligibility.

## Project Roadmap

### Completed

- [x] Core operational utilities
- [x] Validator monitoring
- [x] Report-only watchdog
- [x] Automated snapshot management
- [x] Snapshot integrity verification
- [x] Automatic snapshot recovery
- [x] Encrypted recovery backups
- [x] Security hardening
- [x] Functional and security regression testing
- [x] Systemd automation templates
- [x] Installation documentation
- [x] Configuration examples
- [x] Final static validation
- [x] Published validation evidence

### Future Development

- [ ] Independent native Linux deployment testing
- [ ] Automated CI regression test suite
- [ ] Full disaster recovery exercise
- [ ] Advanced monitoring dashboard
- [ ] Backup retention management
- [ ] Independent security review
- [ ] Additional network and node-version compatibility

## Contributing

Contributions, bug reports, documentation improvements and independent validation are welcome.

Please avoid including credentials, private keys or sensitive operational information in public issues.

## Disclaimer

This is an independent, experimental community project.

It is not an official GenLayer product and does not guarantee uninterrupted validator operation, consensus participation, staking rewards or production readiness.

Operators are responsible for reviewing and testing the toolkit before deployment.

## License

Released under the [MIT License](LICENSE).

## Author

**ierga**

Independent GenLayer validator and community tooling contributor.

Built to support more reliable, transparent and recoverable validator operations.
