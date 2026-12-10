# ierga Validator Toolkit — Installation Guide

## 1. Introduction

The ierga Validator Toolkit is an open-source operational toolkit designed to simplify GenLayer validator monitoring, snapshot management, recovery automation and encrypted configuration backups.

The toolkit complements an existing GenLayer validator installation. It does not replace the official validator software.

## 2. Supported Environment

Reference validation environment:

- GenLayer Clarke Testnet
- GenLayer Node v0.6.1
- GenVM v0.6.0-rc17
- Ubuntu 24.04 LTS
- Systemd 255
- Bash
- Windows Subsystem for Linux 2 (experimental)

Other Linux distributions and validator versions may require configuration adjustments.

## 3. Prerequisites

Before installing the toolkit, ensure that:

- A GenLayer validator is already installed.
- The validator service is managed by systemd.
- The local operations endpoint is available.
- The validator operator account has appropriate filesystem permissions.
- Sufficient storage is available for snapshots and encrypted backups.
- Existing backup and recovery automation has been reviewed.

The default validator service is:

```text
genlayer-node.service
```

The supported local operations endpoint is:

```text
http://127.0.0.1:9153
```

The hardened utilities intentionally restrict operations requests to this local endpoint.

## 4. Install Dependencies

On Ubuntu 24.04:

```bash
sudo apt update

sudo apt install -y \
    git \
    curl \
    jq \
    age \
    tar \
    gzip \
    coreutils \
    util-linux \
    procps \
    gawk \
    grep
```

Verify the required utilities:

```bash
for cmd in bash git curl jq age age-keygen \
    tar gzip sha256sum flock mktemp \
    systemctl awk realpath stat free uptime df
do
    command -v "$cmd" || echo "Missing: $cmd"
done
```

## 5. Download the Toolkit

Clone the repository into a temporary working directory:

```bash
git clone \
    https://github.com/ierga/ierga-validator-toolkit.git \
    "$HOME/ierga-validator-toolkit"
```

Enter the repository:

```bash
cd "$HOME/ierga-validator-toolkit"
```

Record the downloaded revision:

```bash
git rev-parse HEAD
```

Review the downloaded scripts and validation evidence before installation.

For repeatable deployments, use a reviewed release tag or specific commit rather than an unpinned main branch.

## 6. Validate the Scripts

Run Bash syntax checks:

```bash
for script in scripts/*.sh
do
    bash -n "$script" || exit 1
    echo "$script: PASS"
done
```

Generate integrity fingerprints:

```bash
sha256sum scripts/*.sh
```

Compare these fingerprints against the published validation evidence for the corresponding revision.

## 7. Install the Toolkit

The reference systemd templates expect the toolkit at:

```text
/opt/ierga-validator-toolkit
```

Create the installation directories:

```bash
sudo install -d -m 755 \
    /opt/ierga-validator-toolkit/scripts \
    /opt/ierga-validator-toolkit/systemd
```

Install the utilities:

```bash
sudo install -o root -g root -m 755 \
    scripts/*.sh \
    /opt/ierga-validator-toolkit/scripts/
```

Install the systemd templates:

```bash
sudo install -o root -g root -m 644 \
    systemd/*.service \
    systemd/*.timer \
    /opt/ierga-validator-toolkit/systemd/
```

Root ownership prevents the unprivileged validator service account from modifying installed executable code.

These commands do not enable or start any toolkit services.

## 8. Configuration

The reference configuration assumes that the validator runs under the Linux account:

```text
genlayer
```

The reference home directory is:

```text
/home/genlayer
```

If your validator uses a different account or installation directory, adjust the configuration and systemd templates accordingly.

Create the configuration directory:

```bash
sudo install -d -o root -g root -m 755 \
    /etc/ierga-validator-toolkit
```

Create the configuration file:

```bash
sudoedit /etc/ierga-validator-toolkit/toolkit.env
```

Example configuration:

```ini
GENLAYER_OPS_URL=http://127.0.0.1:9153
GENLAYER_NODE_SERVICE=genlayer-node.service
GENLAYER_READY_ATTEMPTS=60
GENLAYER_READY_INTERVAL=10
GENLAYER_MAX_BLOCKS_BEHIND=2
GENLAYER_SNAPSHOT_DIR=/home/genlayer/genlayer-node/clarke/data/node/snapshots
GENLAYER_SNAPSHOT_TOKEN_FILE=/home/genlayer/.config/genlayer/secrets/snapshot.token
```

Restrict configuration permissions:

```bash
sudo chmod 600 \
    /etc/ierga-validator-toolkit/toolkit.env
```

The synchronization threshold of two blocks is a configurable toolkit policy, not an official GenLayer protocol requirement.

The encrypted backup service uses its own environment settings in the backup service template.

Changing directory paths also requires reviewing the corresponding systemd ReadWritePaths settings.

## 9. Snapshot Configuration

The snapshot utility requires a valid node operator token configured in the validator software.

Reference token location:

```text
/home/genlayer/.config/genlayer/secrets/snapshot.token
```

The token file must contain the valid 64-character hexadecimal token accepted by the snapshot utility.

Recommended permissions:

- Secret directory: 700
- Token file: 600
- Snapshot directory: 700

Never publish the operator token, private keys, passwords or validator credentials.

Do not generate a replacement token without coordinating the change with the validator configuration.

The toolkit creates GenVM snapshots. These snapshots are not complete copies of the entire validator database.

## 10. Encrypted Backup Configuration

Create the backup directories as the validator account:

```bash
sudo -u genlayer -H bash -c '
    umask 077
    mkdir -p \
        "$HOME/.config/genlayer-backup" \
        "$HOME/genlayer-backups"
    chmod 700 \
        "$HOME/.config/genlayer-backup" \
        "$HOME/genlayer-backups"
'
```

### Encryption Recipient

Generate an age encryption identity on a separate trusted recovery device:

```bash
umask 077
age-keygen -o recovery-identity.txt
```

Extract the public recipient:

```bash
age-keygen -y recovery-identity.txt > recipient.txt
```

Transfer only the public recipient file to the validator:

```text
/home/genlayer/.config/genlayer-backup/recipient.txt
```

Keep the private recovery identity securely offline.

The hardened backup utility supports native age recipients. SSH recipients and external age plugins are not supported.

### Backup Manifest

Create:

```text
/home/genlayer/.config/genlayer-backup/manifest.txt
```

Example manifest:

```text
# Paths relative to /home/genlayer
.config/genlayer
genlayer-node/clarke/configs/node/config.yaml
genlayer-node/clarke/configs/node/protocol-manifest.json
```

This is an illustrative manifest, not a complete disaster recovery inventory.

Review every selected directory and file before running the backup. Include the configuration and recovery material required by your specific deployment.

Avoid selecting live databases, unnecessary logs, large snapshot directories or the backup destination itself.

Manifest entries must exist and use relative paths. Unsafe paths, duplicate entries and indirect paths are rejected.

Set appropriate ownership and permissions:

```bash
sudo chown genlayer:genlayer \
    /home/genlayer/.config/genlayer-backup/recipient.txt \
    /home/genlayer/.config/genlayer-backup/manifest.txt

sudo chmod 600 \
    /home/genlayer/.config/genlayer-backup/recipient.txt \
    /home/genlayer/.config/genlayer-backup/manifest.txt
```

The backup destination must be owned by the executing account and have permission mode 700.

## 11. Manual Read-Only Validation

Check the validator service:

```bash
systemctl is-active genlayer-node.service
```

Check the operations endpoint:

```bash
curl -q --noproxy '*' -fsS \
    http://127.0.0.1:9153/health | jq
```

Run the monitoring utility:

```bash
sudo -u genlayer -H \
    /opt/ierga-validator-toolkit/scripts/monitor.sh
```

Run the watchdog:

```bash
sudo -u genlayer -H \
    /opt/ierga-validator-toolkit/scripts/watchdog.sh
```

Run the readiness utility:

```bash
sudo -u genlayer -H env \
    GENLAYER_READY_ATTEMPTS=3 \
    GENLAYER_READY_INTERVAL=5 \
    /opt/ierga-validator-toolkit/scripts/wait-for-node.sh
```

These commands use the reference defaults. Custom deployments must supply their corresponding environment settings.

The watchdog is report-only and does not automatically restart the validator.

## 12. Manual Snapshot Operations

After reviewing the snapshot configuration, create a snapshot:

```bash
sudo -u genlayer -H \
    /opt/ierga-validator-toolkit/scripts/create-snapshot.sh
```

Verify the current daily snapshot:

```bash
sudo -u genlayer -H \
    /opt/ierga-validator-toolkit/scripts/check-daily-snapshot.sh
```

Check or recover the daily snapshot:

```bash
sudo -u genlayer -H \
    /opt/ierga-validator-toolkit/scripts/recover-daily-snapshot.sh
```

Recovery creates a replacement snapshot when required and when the configured health checks permit it.

Snapshot recovery does not automatically restore the validator database or restart the node.

Do not run competing snapshot automation against the same destination without reviewing locking and scheduling compatibility.

## 13. Manual Encrypted Backup

After configuring the public recipient and manifest:

```bash
sudo -u genlayer -H \
    /opt/ierga-validator-toolkit/scripts/create-encrypted-backup.sh
```

Expected output files:

```text
genlayer-recovery-YYYYMMDD-HHMMSS.tar.gz.age
genlayer-recovery-YYYYMMDD-HHMMSS.tar.gz.age.sha256
```

Verify the generated checksum from the backup directory:

```bash
sha256sum -c ARCHIVE_NAME.tar.gz.age.sha256
```

Replace ARCHIVE_NAME with the actual generated filename prefix.

Checksum verification confirms file integrity against the recorded checksum. It does not establish that the recovery identity can decrypt the archive.

Perform separate decryption and restoration tests on a trusted recovery device.

## 14. Systemd Installation

Before installing the units, inspect existing automation:

```bash
systemctl list-timers --all --no-pager
```

Review all toolkit service and timer templates.

Verify the installed templates:

```bash
sudo systemd-analyze verify \
    /opt/ierga-validator-toolkit/systemd/*.service \
    /opt/ierga-validator-toolkit/systemd/*.timer
```

For a new installation, copy the reviewed units:

```bash
sudo install -m 644 \
    /opt/ierga-validator-toolkit/systemd/*.service \
    /opt/ierga-validator-toolkit/systemd/*.timer \
    /etc/systemd/system/
```

Do not overwrite existing customized toolkit units without preserving them first.

Reload systemd:

```bash
sudo systemctl daemon-reload
```

This does not automatically activate the toolkit timers.

## 15. Optional Timer Activation

Timer activation is optional and must be performed only after manual validation.

Do not activate duplicate snapshot or recovery schedules alongside existing automation.

Start with the report-only watchdog:

```bash
sudo systemctl start ierga-watchdog.service
```

Review its logs:

```bash
journalctl -u ierga-watchdog.service \
    -n 50 --no-pager
```

After successful runtime validation:

```bash
sudo systemctl enable --now ierga-watchdog.timer
```

For snapshot, recovery and encrypted backup automation, review the destination directories, credentials, service sandbox permissions and existing schedules before activating each timer.

The available activation commands are:

```bash
sudo systemctl enable --now ierga-snapshot.timer
```

```bash
sudo systemctl enable --now ierga-recovery.timer
```

```bash
sudo systemctl enable --now ierga-backup.timer
```

These commands are individual optional actions, not a mandatory installation sequence.

Persistent calendar timers may trigger a missed scheduled operation shortly after activation.

## 16. Default Automation Schedule

| Operation | Schedule |
|---|---|
| GenVM snapshot | Daily at 03:00 |
| Snapshot recovery | Hourly from 03:15 through 23:15 |
| Recovery boot check | Ten minutes after boot |
| Encrypted backup | Daily at 04:30 |
| Watchdog | Five-minute activation interval |
| Watchdog initial check | Two minutes after boot |

Calendar schedules follow the system timezone unless explicitly configured otherwise.

Actual execution times may vary according to systemd timer accuracy, service duration and system availability.

## 17. Monitoring and Troubleshooting

List toolkit timers:

```bash
systemctl list-timers --all --no-pager | grep ierga
```

Inspect watchdog logs:

```bash
journalctl -u ierga-watchdog.service \
    -n 50 --no-pager
```

Inspect snapshot logs:

```bash
journalctl -u ierga-snapshot.service \
    -n 50 --no-pager
```

Inspect recovery logs:

```bash
journalctl -u ierga-recovery.service \
    -n 50 --no-pager
```

Inspect backup logs:

```bash
journalctl -u ierga-backup.service \
    -n 50 --no-pager
```

Common problems include:

- Incorrect validator service name.
- Unavailable local operations endpoint.
- Degraded validator health.
- Excessive synchronization lag.
- Missing or invalid snapshot token.
- Incorrect encryption recipient.
- Missing manifest entries.
- Incorrect filesystem permissions.
- Concurrent backup or snapshot operations.
- Insufficient storage.
- Systemd sandbox restrictions.

A watchdog warning or critical exit code may appear as a failed systemd service. This is intentional reporting behavior and does not mean the watchdog restarted the validator.

Investigate the reported condition before taking corrective action.

## 18. Rollback and Uninstallation

Disable toolkit timers:

```bash
sudo systemctl disable --now \
    ierga-watchdog.timer \
    ierga-snapshot.timer \
    ierga-recovery.timer \
    ierga-backup.timer
```

Check whether any toolkit operations are still running:

```bash
systemctl list-units \
    'ierga-*.service' --all --no-pager
```

Allow active snapshot and backup operations to finish safely before removing the toolkit.

Remove the toolkit units:

```bash
for component in watchdog snapshot recovery backup
do
    sudo rm -f \
        "/etc/systemd/system/ierga-$component.service" \
        "/etc/systemd/system/ierga-$component.timer"
done
```

Reload systemd:

```bash
sudo systemctl daemon-reload
```

Preserve existing snapshots, encrypted backups, recovery identities and configuration files.

Removing the toolkit does not require removing the GenLayer validator.

## 19. Security Recommendations

- Run toolkit operations under an unprivileged validator account.
- Keep installed executable code root-owned.
- Restrict access to configuration and credential files.
- Use local operations endpoints only.
- Store private recovery identities separately from encrypted archives.
- Maintain an independent off-device backup.
- Verify archive checksums regularly.
- Test decryption and isolated restoration.
- Review storage usage and define a retention policy.
- Never publish real credentials or backup archives in the repository.
- Review all code and configuration changes before deployment.

The toolkit does not provide automatic retention management for encrypted backups.

## 20. Validation Status and Limitations

The reference toolkit has undergone functional testing, security regression testing, failure injection, live node integration testing and isolated restoration testing.

All seven hardened scripts passed final Bash validation.

All eight systemd templates passed static verification using isolated executable paths.

Known limitations:

- Full production systemd runtime compatibility remains unverified.
- WSL2 support remains experimental.
- Full disaster recovery on an independent validator host remains unverified.
- Backup and snapshot publication is not fully transactional under abrupt power loss or SIGKILL.
- Filesystem validation does not eliminate every possible concurrent path replacement risk.
- Health checks evaluate reported conditions and do not independently prove consensus participation.
- Metrics parsing is intentionally limited and is not a complete Prometheus parser.
- Security regression testing is not an independent security audit.
- Validator rewards and network eligibility are not guaranteed.

Review the repository evidence directory for detailed validation results.

## 21. Project Information

Repository:

https://github.com/ierga/ierga-validator-toolkit

License: MIT

Maintainer: ierga

The toolkit is an independent community contribution and is not an official GenLayer software distribution.

Use responsibly and validate against your own deployment environment.
