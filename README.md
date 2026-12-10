# ierga Validator Toolkit

Open-source automation, monitoring, and recovery tools for GenLayer validators.

![License](https://img.shields.io/badge/License-MIT-green)
![Network](https://img.shields.io/badge/Network-Clarke-blue)
![Platform](https://img.shields.io/badge/Platform-Ubuntu%20%7C%20WSL2-orange)
![Status](https://img.shields.io/badge/Status-Experimental-yellow)

## Overview

ierga Validator Toolkit is designed to simplify the operation,
maintenance, monitoring, and recovery of GenLayer validator nodes.

The project is based on practical experience operating an active,
portal-verified validator on the GenLayer Clarke Testnet.

Its objective is to reduce manual intervention, improve operational
reliability, and make validator participation more accessible to
independent node operators.

## Features

- Automated validator startup using systemd
- Automatic node process recovery
- Windows WSL2 KeepAlive and watchdog automation
- Scheduled GenVM snapshots
- SHA-256 snapshot integrity verification
- Automatic missing snapshot recovery
- Encrypted configuration backups
- Local validator health monitoring
- Consensus performance monitoring
- Centralized monitoring integration guidance

## Architecture

```mermaid
flowchart TD
    A[Windows Host] --> B[WSL2 Ubuntu]
    W[Windows Watchdog] --> B
    B --> C[Systemd Service]
    C --> D[GenLayer Validator]
    D --> E[Clarke Testnet]
    D --> F[Local Health and Metrics]
    F --> G[Monitoring]
    D --> H[GenVM Snapshots]
    H --> I[Integrity Verification]
    I --> J[Snapshot Recovery]
```

## Reference Environment

| Component | Configuration |
|---|---|
| Network | GenLayer Clarke Testnet |
| Validator | ierga |
| Node version | v0.6.1 |
| GenVM version | v0.6.0-rc17 |
| Operating system | Ubuntu 24.04 LTS |
| Host platform | Windows 10 / WSL2 |
| Process management | systemd |
| Container runtime | Docker |
| Monitoring | Prometheus / Grafana Alloy |
| Backup encryption | age |
| Integrity verification | SHA-256 |

## Validation Results

The original operational implementation has demonstrated:

| Test | Result |
|---|---|
| Validator registration | Passed |
| Blockchain synchronization | Passed |
| Automatic startup after reboot | Passed |
| Windows watchdog recovery | Passed |
| Scheduled snapshot creation | Passed |
| Snapshot checksum verification | Passed |
| Isolated GenVM snapshot restoration | Passed |
| Missing snapshot recovery | Passed |
| Encrypted backup verification | Passed |
| 24-hour local process stability | Passed |
| Central monitoring connectivity | Confirmed |
| Active validator membership | Confirmed |
| GenLayer Portal verification | Confirmed |
| Automatic epoch advancement | Passed |
| Automatic validator priming | Passed |
| Live consensus execution | Pending |
| Full disaster recovery | Pending |

These results describe the original validator deployment.
The reusable public toolkit requires separate validation.

The local stability test included an internet interruption
and does not establish uninterrupted network availability.

## Security

Never publish:

- Validator or operator private keys
- Wallet keystore files
- RPC authentication credentials
- LLM provider API keys
- Monitoring credentials
- Node passwords
- Private environment files
- Encrypted recovery archives

Always review configuration templates and scripts before deployment.

## Limitations

This project is experimental and is not an official GenLayer product.

WSL2 operation is not presented as an officially supported production
deployment. Operators should follow current GenLayer hardware and
software requirements.

The toolkit does not guarantee zero downtime, successful consensus
participation, staking rewards, or protection against slashing.

## Development Roadmap

- [ ] Publish sanitized Linux automation scripts
- [ ] Publish Windows watchdog utilities
- [ ] Publish systemd services and timers
- [ ] Add local monitoring utilities
- [ ] Add installation and recovery documentation
- [ ] Publish sanitized testing evidence
- [ ] Validate the reusable toolkit
- [ ] Publish the first release

## Official Resources

- GenLayer: https://genlayer.com
- Documentation: https://docs.genlayer.com
- GitHub: https://github.com/genlayerlabs
- Portal: https://portal.genlayer.foundation

## Contributing

Community feedback, bug reports, improvements, and pull requests
are welcome.

## License

Released under the MIT License.

## Author

Developed by ierga, an independent GenLayer validator.

Built to support reliable, accessible, and decentralized AI consensus
infrastructure.
