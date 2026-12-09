# ⚡ Kendrick Server Toolkit

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Linux-orange?style=for-the-badge&logo=linux&logoColor=white" />
  <img src="https://img.shields.io/badge/Language-Bash-121011?style=for-the-badge&logo=gnubash&logoColor=white" />
  <img src="https://img.shields.io/badge/Version-1.0.0-blue?style=for-the-badge" />
  <img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge" />
</p>

<p align="center">
  A powerful all-in-one toolkit for managing, monitoring and maintaining Linux servers.
  <br />
  <b>Simple commands. Powerful tools. Full control.</b>
</p>

<p align="center">
  <a href="#-installation">Installation</a> •
  <a href="#-features">Features</a> •
  <a href="#-usage">Usage</a> •
  <a href="#-supported-systems">Compatibility</a>
</p>

---

## 🚀 Installation

Get started instantly with a single command:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/kendrickcodes98/Kendrick-Server-Toolkit/refs/heads/main/kendrick-server-toolkit.sh)
```

**Alternative installation using wget:**

```bash
bash <(wget -qO- https://raw.githubusercontent.com/kendrickcodes98/Kendrick-Server-Toolkit/refs/heads/main/kendrick-server-toolkit.sh)
```

For administrative operations, run with root privileges:

```bash
sudo bash <(curl -fsSL https://raw.githubusercontent.com/kendrickcodes98/Kendrick-Server-Toolkit/refs/heads/main/kendrick-server-toolkit.sh)
```

## ✨ Features

| Icon | Module | Description |
|:---:|---|---|
| 🖥️ | System Information | CPU, RAM, kernel and hardware details |
| 📊 | Resource Monitor | Memory, CPU and disk usage |
| 💾 | Storage Manager | Disks, partitions, ZFS and LVM |
| 🌐 | Network Diagnostics | DNS, ping, routing and port testing |
| 🐳 | Docker Manager | Containers, images, logs and volumes |
| ⚙️ | Proxmox Manager | VM, LXC and storage management |
| 🔧 | Service Manager | Start, stop and manage systemd services |
| 📜 | Log Analyzer | Inspect system, SSH and kernel logs |
| 📦 | Backup Manager | Create, verify and restore archives |
| 🛡️ | Security Audit | SSH, firewall and listening-port checks |
| 🔄 | Maintenance | Package updates and system cleanup |
| 👥 | User & Process Tools | Manage and inspect users and processes |
| 📋 | Diagnostic Reports | Generate detailed server reports |

## 🎯 Supported Systems

<p>
  <img src="https://img.shields.io/badge/Ubuntu-E95420?style=flat-square&logo=ubuntu&logoColor=white" />
  <img src="https://img.shields.io/badge/Debian-A81D33?style=flat-square&logo=debian&logoColor=white" />
  <img src="https://img.shields.io/badge/Proxmox-E57000?style=flat-square&logo=proxmox&logoColor=white" />
  <img src="https://img.shields.io/badge/Linux-Compatible-2C3E50?style=flat-square&logo=linux&logoColor=white" />
</p>

Designed for Ubuntu, Debian and Proxmox VE. Some features depend on available system utilities.

## 💻 Usage

Run the toolkit:

```bash
chmod +x kendrick-server-toolkit.sh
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

## 🔒 Safety

- Read-only operations by default.
- Confirmation prompts for potentially destructive actions.
- No automatic installation of dependencies.
- Backup and restore functionality.
- Administrative permissions required only for privileged operations.

**Always review an operation before confirming changes to your server.**

## 📂 Project Structure

```text
Kendrick-Server-Toolkit/
│
├── kendrick-server-toolkit.sh
└── README.md
```

## 📜 License

This project is licensed under the [MIT License](LICENSE).

---

<p align="center">
  <b>⚡ Kendrick Server Toolkit</b>
  <br />
  Built for Linux. Made for server administrators.
  <br /><br />
  <sub>Developed by Kendrick.</sub>
</p>
