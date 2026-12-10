# Security Policy

## Project Status

The ierga Validator Toolkit is an independent, experimental,
open-source project for GenLayer validator operations.

Security controls are designed to reduce operational risks.
The project has not undergone an independent security audit
and should not be considered production-certified software.

## Supported Versions

| Version | Security Maintenance |
|---|---|
| Current main branch | Best effort |
| Upcoming v1.0.x | Best effort after release |
| Older development revisions | Not supported |

Security maintenance is provided on a voluntary basis.
No guaranteed response or remediation timeline is established.

## Reporting a Vulnerability

Please report suspected security vulnerabilities privately.

Repository:

https://github.com/ierga/ierga-validator-toolkit

Use GitHub's private vulnerability reporting feature
if it is available in the repository's Security section.

If private reporting is unavailable, open a general issue
requesting a private communication channel without revealing
the vulnerability or sensitive technical details.

Do not publicly disclose exploitable vulnerabilities
before allowing reasonable time for investigation.

A useful vulnerability report should include:

- Affected toolkit component
- Affected version or commit
- Operating system and environment
- Description of the vulnerability
- Potential security impact
- Safe reproduction instructions
- Suggested mitigation, if available

Use synthetic data and isolated test environments
when reproducing security issues.

## Security Scope

Security reports are particularly welcome for:

- Credential exposure
- Command or argument injection
- Unsafe filesystem operations
- Symbolic-link and hard-link vulnerabilities
- Path traversal
- Archive integrity failures
- Encryption and backup handling
- Concurrent execution and locking failures
- Unsafe endpoint configuration
- Proxy-related credential exposure
- Systemd privilege and permission configuration
- Incomplete failure cleanup
- Unintended validator service disruption

## Security Architecture

The toolkit implements defensive controls including:

- Restricted default file permissions
- Local operations API enforcement
- Explicit curl proxy bypass
- Dependency and configuration validation
- Selected unsafe-path rejection
- Advisory execution locks
- SHA-256 integrity verification
- GenVM snapshot metadata validation
- Native age public-key encryption
- Temporary file cleanup
- Non-overwriting archive publication
- Failure-specific exit codes
- Report-only watchdog operation
- Restricted systemd service templates

These controls provide defense in depth but do not
eliminate all security or operational risks.

## Credential Protection

Never publish or include the following in issue reports,
screenshots, logs, documentation or repository commits:

- Validator private keys
- Operator keystores
- Wallet recovery phrases
- RPC authentication credentials
- LLM provider API keys
- Monitoring authentication tokens
- Snapshot authorization tokens
- Validator passwords
- Private age decryption identities
- Production environment files
- Unencrypted recovery archives
- Sensitive validator configuration

If a credential is accidentally exposed, treat it as
potentially compromised and rotate or revoke it where possible.

Removing a credential from a GitHub file does not
necessarily remove it from Git history.

## Encrypted Backup Security

Encrypted backups use native age public recipients.

Operators should:

- Generate recovery identities in a trusted environment.
- Keep private decryption identities outside the validator.
- Transfer only public recipients to the validator.
- Maintain secure offline recovery identity copies.
- Review backup manifest entries before execution.
- Verify archive checksums independently.
- Periodically test decryption and isolated restoration.
- Maintain encrypted backups on separate storage.

SHA-256 checksums detect corruption when compared against
a trusted reference. They do not independently establish
archive authenticity against a malicious attacker.

Successful encryption does not guarantee that a backup
contains everything required for full validator recovery.

## Operational Safety

Before installing or enabling toolkit automation:

- Review all scripts and configuration files.
- Verify dependencies and supported versions.
- Confirm service names and filesystem paths.
- Review systemd sandbox restrictions.
- Check directory ownership and permissions.
- Avoid running duplicate snapshot or recovery timers.
- Test using synthetic data before production deployment.
- Preserve existing operational recovery procedures.

Do not start a second validator instance using the same
operator identity during recovery testing.

The watchdog is report-only and does not automatically
restart the validator.

## Known Security Limitations

The following limitations remain:

- No independent security audit has been completed.
- Filesystem checks do not eliminate all race conditions.
- Advisory locks cannot control unrelated external processes.
- Archive and checksum publication is not jointly atomic.
- Abrupt termination may leave incomplete artifacts.
- Selected path validation does not cover every possible
  filesystem attack.
- Health validation does not independently prove
  consensus participation.
- Metrics validation is not a complete Prometheus parser.
- Full validator disaster recovery remains unverified.
- Systemd static validation does not establish complete
  runtime sandbox compatibility.
- WSL2 operation remains experimental.
- Compatibility with other environments and node versions
  requires independent validation.

## Validation Evidence

Security and functional validation records are available in:

[evidence/](evidence/)

Installation and configuration requirements are documented in:

[Installation Guide](docs/INSTALLATION.md)

## Responsible Disclosure

Security researchers are encouraged to:

- Use isolated test environments.
- Avoid accessing real validator credentials.
- Avoid disrupting active validator services.
- Avoid testing against third-party systems without permission.
- Provide reproducible and appropriately redacted reports.
- Coordinate public disclosure where practical.

## Disclaimer

The toolkit is provided under the MIT License without
warranty of any kind.

Operators remain responsible for their validator security,
credential management, backup integrity and deployment decisions.

This project is not an official GenLayer security product.

## Maintainer

ierga

Independent GenLayer validator and community tooling contributor.
