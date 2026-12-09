# Kendrick Server Toolkit

A powerful all-in-one Bash toolkit for managing and monitoring Linux servers.

Designed for Ubuntu, Debian and Proxmox VE.

## Installation

Run this single command:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/kendrickcodes98/Kendrick-Server-Toolkit/refs/heads/main/kendrick-server-toolkit.sh)
```

Or using wget:

```bash
bash <(wget -qO- https://raw.githubusercontent.com/kendrickcodes98/Kendrick-Server-Toolkit/refs/heads/main/kendrick-server-toolkit.sh)
```

## Features

- System information and hardware overview
- CPU, RAM and resource monitoring
- Storage and disk management
- Network diagnostics and connectivity tests
- Docker container management
- Proxmox VE management
- Linux service management
- System log analyzer
- Backup and restore manager
- Read-only security audit
- Package maintenance
- User and process management
- Firewall status inspection
- Diagnostic report generation

## Supported Systems

- Ubuntu
- Debian
- Proxmox VE
- Other systemd-based Linux distributions (some features may vary)

## Requirements

- Bash
- curl or wget
- Linux environment
- Root privileges for administrative operations

The toolkit detects optional utilities automatically. It does not install packages automatically.

## Usage

Launch the toolkit:

```bash
sudo ./kendrick-server-toolkit.sh
```

Check the version:

```bash
./kendrick-server-toolkit.sh --version
```

View help:

```bash
./kendrick-server-toolkit.sh --help
```

## Safety

- Read-only operations by default.
- Confirmation required for potentially destructive operations.
- No automatic package installation.
- Backups are stored locally.

Always review commands before confirming operations that modify your server.

## License

MIT License.

---

**Kendrick Server Toolkit**  
Built for Linux server administrators.
