#!/usr/bin/env bash
#
# Kendrick Server Toolkit
# A menu-driven Linux administration toolkit for Ubuntu, Debian and Proxmox VE.
# Designed to be read-only by default. Destructive actions require confirmation.
#
# Install:
#   chmod +x kendrick-server-toolkit.sh
#   sudo ./kendrick-server-toolkit.sh
#
# Optional install:
#   sudo install -m 0755 kendrick-server-toolkit.sh /usr/local/bin/kst
#   sudo kst
#
# No packages are installed automatically.

set -o pipefail
IFS=$'\n\t'

APP_NAME="Kendrick Server Toolkit"
APP_VERSION="1.0.0"
APP_COMMAND="${0##*/}"
LOG_DIR="${HOME}/.local/state/kendrick-server-toolkit"
LOG_FILE="${LOG_DIR}/toolkit.log"
BACKUP_BASE="${HOME}/server-backups"

mkdir -p "$LOG_DIR" 2>/dev/null || true

# ---------- Colours and output ----------

if [[ -t 1 ]]; then
    C_RESET=$'\033[0m'
    C_BOLD=$'\033[1m'
    C_DIM=$'\033[2m'
    C_RED=$'\033[31m'
    C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'
    C_BLUE=$'\033[34m'
    C_CYAN=$'\033[36m'
else
    C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN=""
    C_YELLOW="" C_BLUE="" C_CYAN=""
fi

log() {
    printf '[%s] %s\n' "$(date '+%F %T')" "$*" >> "$LOG_FILE" 2>/dev/null || true
}

info()    { printf '%s[INFO]%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
success() { printf '%s[ OK ]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()    { printf '%s[WARN]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
error()   { printf '%s[FAIL]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
section() {
    printf '\n%s%s── %s ──%s\n' "$C_BOLD" "$C_CYAN" "$*" "$C_RESET"
}
pause() {
    printf '\nPress Enter to continue...'
    read -r _
}
line() { printf '%s\n' '────────────────────────────────────────────────────────────'; }

have() { command -v "$1" >/dev/null 2>&1; }

run_cmd() {
    if have "$1"; then
        "$@"
    else
        warn "Command not installed: $1"
        return 127
    fi
}

need_root() {
    if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
        error "This action needs root privileges. Run the toolkit with sudo."
        return 1
    fi
}

confirm() {
    local prompt="${1:-Are you sure?}"
    local answer
    printf '%s [y/N]: ' "$prompt"
    read -r answer
    [[ "$answer" =~ ^([yY]|[yY][eE][sS])$ ]]
}

ask_value() {
    local prompt="$1" __var="$2" value
    printf '%s' "$prompt"
    read -r value
    printf -v "$__var" '%s' "$value"
}

show_command() {
    printf '%s$%s ' "$C_DIM" "$C_RESET"
    printf '%q ' "$@"
    printf '\n'
}

safe_run() {
    show_command "$@"
    "$@"
    local rc=$?
    log "Command exit=$rc: $(printf '%q ' "$@")"
    return "$rc"
}

detect_os() {
    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        . /etc/os-release
        printf '%s (%s)' "${PRETTY_NAME:-Linux}" "${ID:-unknown}"
    else
        uname -s
    fi
}

is_proxmox() {
    [[ -d /etc/pve ]] || have pveversion
}

human_bytes() {
    if have numfmt; then
        numfmt --to=iec --suffix=B "${1:-0}" 2>/dev/null || printf '%s bytes' "$1"
    else
        printf '%s bytes' "$1"
    fi
}

# ---------- Header and dashboard ----------

draw_header() {
    clear 2>/dev/null || true
    printf '%s' "$C_CYAN"
    cat <<'EOF'
  _  __                _       _      _____
 | |/ /               | |     (_)    / ____|
 | ' / ___ _ ____   __| |_ __  _  ___| (___   ___ _ ____   _____ _ __
 |  < / _ \ '_ \ \ / /| | '_ \| |/ __|\___ \ / _ \ '__\ \ / / _ \ '__|
 | . \  __/ | | \ V / | | | | | | (__ ____) |  __/ |   \ V /  __/ |
 |_|\_\___|_| |_|\_/  |_|_| |_|_|\___|_____/ \___|_|    \_/ \___|_|
EOF
    printf '%s%s v%s%s\n' "$C_BOLD" "$APP_NAME" "$APP_VERSION" "$C_RESET"
    line
}

dashboard() {
    section "SERVER OVERVIEW"
    printf ' Hostname : %s\n' "$(hostname 2>/dev/null || echo unknown)"
    printf ' OS       : %s\n' "$(detect_os)"
    printf ' Kernel   : %s\n' "$(uname -r)"
    printf ' Uptime   : %s\n' "$(uptime -p 2>/dev/null || uptime 2>/dev/null)"
    printf ' User     : %s%s%s\n' "$(id -un)" "$([[ $EUID -eq 0 ]] && echo ' (root)' || true)" ""
    if have ip; then
        printf ' IPv4     : '
        ip -4 -o addr show scope global 2>/dev/null | awk '{print $2" "$4}' | paste -sd ', ' - || true
    fi
    if have free; then
        printf ' Memory   : '
        free -h 2>/dev/null | awk '/^Mem:/ {printf "%s used / %s total (%s available)\n",$3,$2,$7}'
    fi
    if have df; then
        printf ' Root disk: '
        df -hP / 2>/dev/null | awk 'NR==2 {printf "%s used / %s (%s)\n",$3,$2,$5}'
    fi
    printf ' Platform : '
    if is_proxmox; then echo "Proxmox VE detected"; else echo "Standard Linux"; fi
    line
}

# ---------- System information ----------

system_information() {
    draw_header
    section "SYSTEM INFORMATION"
    printf 'Hostname:       %s\n' "$(hostname -f 2>/dev/null || hostname)"
    printf 'Operating sys.: %s\n' "$(detect_os)"
    printf 'Kernel:         %s\n' "$(uname -srmo)"
    printf 'Architecture:   %s\n' "$(uname -m)"
    printf 'Boot time:      %s\n' "$(uptime -s 2>/dev/null || echo unavailable)"
    printf 'Current time:   %s\n' "$(date)"
    printf 'Logged-in users:\n'
    who 2>/dev/null || true
    printf '\nCPU:\n'
    if have lscpu; then
        lscpu | grep -E '^(Model name|Socket|Core|Thread|CPU\(s\)|Virtualization):' | head -n 12
    else
        grep -m1 'model name' /proc/cpuinfo 2>/dev/null || true
    fi
    printf '\nMemory:\n'
    free -h 2>/dev/null || grep -E 'MemTotal|MemAvailable|SwapTotal|SwapFree' /proc/meminfo
    printf '\nBlock devices:\n'
    lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,MODEL 2>/dev/null || true
    printf '\nPCI network/controllers (if lspci exists):\n'
    if have lspci; then lspci | grep -Ei 'ethernet|network|raid|sata|nvme' || true; else echo "lspci not installed"; fi
    pause
}

# ---------- Resource monitoring ----------

resource_monitor() {
    draw_header
    section "RESOURCE MONITOR"
    printf 'Load average: '
    cat /proc/loadavg 2>/dev/null || true
    printf '\nMemory:\n'
    free -h 2>/dev/null || true
    printf '\nDisk usage:\n'
    df -hT -x tmpfs -x devtmpfs 2>/dev/null || df -h
    printf '\nTop CPU processes:\n'
    ps -eo pid,ppid,user,%cpu,%mem,stat,comm --sort=-%cpu 2>/dev/null | head -n 12
    printf '\nTop memory processes:\n'
    ps -eo pid,ppid,user,%cpu,%mem,stat,comm --sort=-%mem 2>/dev/null | head -n 12
    printf '\nNetwork interface counters:\n'
    if have ip; then ip -s link 2>/dev/null | head -n 60; fi
    printf '\nPressure stall information (if supported):\n'
    for f in /proc/pressure/cpu /proc/pressure/memory /proc/pressure/io; do
        [[ -r "$f" ]] && { echo "--- $f"; cat "$f"; }
    done
    pause
}

live_monitor() {
    if have htop; then
        htop
    elif have top; then
        top
    else
        warn "Neither htop nor top is available."
        pause
    fi
}

# ---------- Storage tools ----------

storage_manager() {
    while true; do
        draw_header
        section "STORAGE MANAGER"
        cat <<'EOF'
 [1] Block devices and partitions
 [2] Mounted filesystem usage
 [3] Find largest directories (current filesystem)
 [4] Find largest files (selected path)
 [5] Inode usage
 [6] Disk / SMART information
 [7] ZFS pool status
 [8] LVM overview
 [0] Back
EOF
        read -rp "Select: " choice
        case "$choice" in
            1)
                lsblk -e7 -o NAME,PATH,SIZE,TYPE,FSTYPE,FSVER,LABEL,UUID,MOUNTPOINTS,MODEL 2>/dev/null || true
                pause ;;
            2)
                df -hT -x tmpfs -x devtmpfs 2>/dev/null || df -h
                pause ;;
            3)
                local path
                ask_value "Directory to inspect [ / ]: " path
                path="${path:-/}"
                [[ -d "$path" ]] || { error "Directory does not exist."; pause; continue; }
                du -xhd1 "$path" 2>/dev/null | sort -h | tail -n 25
                pause ;;
            4)
                local path
                ask_value "Directory to search [ /var ]: " path
                path="${path:-/var}"
                [[ -d "$path" ]] || { error "Directory does not exist."; pause; continue; }
                find "$path" -xdev -type f -printf '%s\t%p\n' 2>/dev/null | sort -nr | head -n 30 |
                    while IFS=$'\t' read -r size file; do printf '%10s  %s\n' "$(human_bytes "$size")" "$file"; done
                pause ;;
            5)
                df -ih 2>/dev/null || true
                pause ;;
            6)
                if have smartctl; then
                    lsblk -dn -o NAME,TYPE | awk '$2=="disk"{print "/dev/"$1}' |
                    while read -r disk; do echo "--- $disk ---"; smartctl -H "$disk" 2>&1 | head -n 20; done
                else
                    warn "smartctl is not installed. No package will be installed automatically."
                    lsblk -o NAME,SIZE,MODEL,TYPE
                fi
                pause ;;
            7)
                if have zpool; then zpool status; zpool list; else warn "ZFS tools not installed."; fi
                pause ;;
            8)
                if have pvs; then pvs; vgs; lvs -a -o +devices; else warn "LVM tools not installed."; fi
                pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Network diagnostics ----------

network_diagnostics() {
    while true; do
        draw_header
        section "NETWORK DIAGNOSTICS"
        cat <<'EOF'
 [1] Interfaces and addresses
 [2] Routing table
 [3] DNS configuration and lookup
 [4] Ping test
 [5] Trace route
 [6] Listening ports and sockets
 [7] Network statistics
 [8] Test TCP connection
 [9] Public IP lookup (external service)
 [0] Back
EOF
        read -rp "Select: " choice
        case "$choice" in
            1) ip -br addr 2>/dev/null || ifconfig -a 2>/dev/null || true; pause ;;
            2) ip route; echo; ip -6 route 2>/dev/null || true; pause ;;
            3)
                echo "--- resolv.conf ---"; cat /etc/resolv.conf 2>/dev/null
                if have resolvectl; then echo; resolvectl status | head -n 80; fi
                local host
                ask_value "Hostname to resolve (blank to skip): " host
                [[ -n "$host" ]] && { getent ahosts "$host" 2>/dev/null || warn "Lookup failed."; }
                pause ;;
            4)
                local host
                ask_value "Host to ping [1.1.1.1]: " host
                ping -c 4 -W 2 "${host:-1.1.1.1}"
                pause ;;
            5)
                local host
                ask_value "Destination [1.1.1.1]: " host
                if have tracepath; then tracepath "$host"
                elif have traceroute; then traceroute "$host"
                else warn "Install tracepath or traceroute to use this feature."; fi
                pause ;;
            6)
                if have ss; then ss -tulpen; else netstat -tulpen 2>/dev/null || true; fi
                pause ;;
            7)
                ip -s link 2>/dev/null
                if have nstat; then echo; nstat -az 2>/dev/null | head -n 60; fi
                pause ;;
            8)
                local host port
                ask_value "Hostname/IP: " host
                ask_value "TCP port: " port
                if [[ "$port" =~ ^[0-9]+$ ]] && ((port >= 1 && port <= 65535)); then
                    if have nc; then nc -vz -w 5 "$host" "$port"
                    elif have timeout; then timeout 5 bash -c ":</dev/tcp/$host/$port" && success "TCP connection succeeded." || warn "TCP connection failed."
                    else warn "Install netcat or timeout support."; fi
                else error "Invalid port."; fi
                pause ;;
            9)
                warn "This contacts an external IP-check service."
                if have curl; then curl -4fsS --max-time 8 https://api.ipify.org; echo
                else warn "curl is not installed."; fi
                pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Docker manager ----------

docker_manager() {
    if ! have docker; then
        warn "Docker is not installed or not in PATH."
        pause
        return
    fi
    while true; do
        draw_header
        section "DOCKER MANAGER"
        cat <<'EOF'
 [1] Docker version and info
 [2] List containers
 [3] Container resource usage
 [4] View container logs
 [5] Inspect container
 [6] Start container
 [7] Stop container
 [8] Restart container
 [9] List images
 [10] List volumes
 [11] Docker disk usage
 [12] Prune stopped containers (destructive)
 [13] Prune dangling images (destructive)
 [0] Back
EOF
        read -rp "Select: " choice
        local id
        case "$choice" in
            1) docker version; docker info 2>/dev/null | head -n 60; pause ;;
            2) docker ps -a --no-trunc; pause ;;
            3) docker stats --no-stream 2>/dev/null || true; pause ;;
            4)
                ask_value "Container name/ID: " id
                [[ -n "$id" ]] && docker logs --tail 200 "$id" 2>&1
                pause ;;
            5)
                ask_value "Container name/ID: " id
                [[ -n "$id" ]] && docker inspect "$id" | (have jq && jq '.[0] | {Name,State,Config,NetworkSettings}' || cat)
                pause ;;
            6)
                ask_value "Container name/ID: " id
                [[ -n "$id" ]] && safe_run docker start "$id"
                pause ;;
            7)
                ask_value "Container name/ID: " id
                if [[ -n "$id" ]] && confirm "Stop container '$id'?"; then safe_run docker stop "$id"; fi
                pause ;;
            8)
                ask_value "Container name/ID: " id
                if [[ -n "$id" ]] && confirm "Restart container '$id'?"; then safe_run docker restart "$id"; fi
                pause ;;
            9) docker image ls; pause ;;
            10) docker volume ls; pause ;;
            11) docker system df -v; pause ;;
            12)
                docker ps -a --filter status=exited
                if confirm "Remove all stopped containers?"; then safe_run docker container prune; fi
                pause ;;
            13)
                docker images --filter dangling=true
                if confirm "Remove dangling images?"; then safe_run docker image prune; fi
                pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Proxmox manager ----------

proxmox_manager() {
    if ! is_proxmox; then
        warn "Proxmox VE does not appear to be installed on this host."
        pause
        return
    fi
    while true; do
        draw_header
        section "PROXMOX VE MANAGER"
        cat <<'EOF'
 [1] Proxmox version
 [2] VM list
 [3] Container list
 [4] Storage status
 [5] Cluster status
 [6] Node status
 [7] VM configuration
 [8] Start VM
 [9] Shutdown VM
 [10] Stop VM (forceful)
 [11] Start container
 [12] Shutdown container
 [13] Recent task list
 [0] Back
EOF
        read -rp "Select: " choice
        local id
        case "$choice" in
            1) pveversion -v 2>/dev/null || true; pause ;;
            2) qm list 2>/dev/null || true; pause ;;
            3) pct list 2>/dev/null || true; pause ;;
            4) pvesm status 2>/dev/null || true; zpool list 2>/dev/null || true; pause ;;
            5) pvecm status 2>&1 || true; pause ;;
            6) pvesh get /nodes/localhost/status 2>/dev/null | head -n 100 || hostname; pause ;;
            7)
                qm list
                ask_value "VMID: " id
                [[ "$id" =~ ^[0-9]+$ ]] && qm config "$id"
                pause ;;
            8)
                qm list
                ask_value "VMID: " id
                [[ "$id" =~ ^[0-9]+$ ]] && safe_run qm start "$id"
                pause ;;
            9)
                qm list
                ask_value "VMID: " id
                if [[ "$id" =~ ^[0-9]+$ ]] && confirm "Request graceful shutdown of VM $id?"; then safe_run qm shutdown "$id"; fi
                pause ;;
            10)
                qm list
                ask_value "VMID: " id
                warn "A forced stop can cause guest data loss."
                if [[ "$id" =~ ^[0-9]+$ ]] && confirm "FORCE STOP VM $id?"; then safe_run qm stop "$id"; fi
                pause ;;
            11)
                pct list
                ask_value "CTID: " id
                [[ "$id" =~ ^[0-9]+$ ]] && safe_run pct start "$id"
                pause ;;
            12)
                pct list
                ask_value "CTID: " id
                if [[ "$id" =~ ^[0-9]+$ ]] && confirm "Request shutdown of container $id?"; then safe_run pct shutdown "$id"; fi
                pause ;;
            13) pvenode task list --limit 30 2>/dev/null || pvesh get /nodes/localhost/tasks 2>/dev/null | head -n 80; pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Service manager ----------

service_manager() {
    if ! have systemctl; then warn "systemctl is unavailable."; pause; return; fi
    while true; do
        draw_header
        section "SERVICE MANAGER"
        cat <<'EOF'
 [1] Failed services
 [2] List running services
 [3] Service status
 [4] Start service
 [5] Stop service
 [6] Restart service
 [7] Enable service at boot
 [8] Disable service at boot
 [9] Recent system journal
 [10] Recent boot errors
 [0] Back
EOF
        read -rp "Select: " choice
        local service
        case "$choice" in
            1) systemctl --failed; pause ;;
            2) systemctl list-units --type=service --state=running --no-pager; pause ;;
            3)
                ask_value "Service name: " service
                [[ -n "$service" ]] && systemctl status "$service" --no-pager -l
                pause ;;
            4)
                need_root || { pause; continue; }
                ask_value "Service name: " service
                [[ -n "$service" ]] && safe_run systemctl start "$service"
                pause ;;
            5)
                need_root || { pause; continue; }
                ask_value "Service name: " service
                if [[ -n "$service" ]] && confirm "Stop service '$service'?"; then safe_run systemctl stop "$service"; fi
                pause ;;
            6)
                need_root || { pause; continue; }
                ask_value "Service name: " service
                if [[ -n "$service" ]] && confirm "Restart service '$service'?"; then safe_run systemctl restart "$service"; fi
                pause ;;
            7)
                need_root || { pause; continue; }
                ask_value "Service name: " service
                [[ -n "$service" ]] && safe_run systemctl enable "$service"
                pause ;;
            8)
                need_root || { pause; continue; }
                ask_value "Service name: " service
                if [[ -n "$service" ]] && confirm "Disable '$service' at boot?"; then safe_run systemctl disable "$service"; fi
                pause ;;
            9) journalctl -n 100 --no-pager 2>/dev/null || true; pause ;;
            10) journalctl -p err -b --no-pager 2>/dev/null | tail -n 120; pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Log analyzer ----------

log_analyzer() {
    while true; do
        draw_header
        section "LOG ANALYZER"
        cat <<'EOF'
 [1] Recent system logs
 [2] Errors from current boot
 [3] SSH service logs
 [4] Kernel warnings and errors
 [5] Search a log file for a phrase
 [6] Authentication log tail
 [0] Back
EOF
        read -rp "Select: " choice
        case "$choice" in
            1) journalctl -n 150 --no-pager 2>/dev/null || tail -n 150 /var/log/syslog 2>/dev/null; pause ;;
            2) journalctl -p warning -b --no-pager 2>/dev/null | tail -n 180; pause ;;
            3) journalctl -u ssh -u sshd -n 120 --no-pager 2>/dev/null || true; pause ;;
            4) dmesg --level=err,warn 2>/dev/null | tail -n 150 || dmesg | tail -n 150; pause ;;
            5)
                local file phrase
                ask_value "Log file path: " file
                ask_value "Text to search: " phrase
                if [[ -f "$file" && -n "$phrase" ]]; then grep -inF -- "$phrase" "$file" | tail -n 150 || true
                else error "File not found or empty search phrase."; fi
                pause ;;
            6)
                if [[ -r /var/log/auth.log ]]; then tail -n 120 /var/log/auth.log
                elif [[ -r /var/log/secure ]]; then tail -n 120 /var/log/secure
                else journalctl -u ssh -n 120 --no-pager 2>/dev/null || true; fi
                pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Backup and restore ----------

backup_manager() {
    mkdir -p "$BACKUP_BASE" 2>/dev/null || true
    while true; do
        draw_header
        section "BACKUP MANAGER"
        printf 'Backup directory: %s\n' "$BACKUP_BASE"
        cat <<'EOF'
 [1] Create compressed folder backup
 [2] List toolkit backups
 [3] Verify archive integrity
 [4] Extract backup to a chosen directory
 [5] Change backup directory
 [0] Back
EOF
        read -rp "Select: " choice
        local source destination archive name
        case "$choice" in
            1)
                ask_value "Folder to back up: " source
                if [[ ! -d "$source" ]]; then error "Folder does not exist."; pause; continue; fi
                name="$(basename "${source%/}")_$(date +%Y%m%d_%H%M%S).tar.gz"
                destination="$BACKUP_BASE/$name"
                if have tar; then
                    info "Creating: $destination"
                    if tar -czpf "$destination" -C "$(dirname "$source")" "$(basename "$source")"; then
                        success "Backup created."
                        log "Backup created: $destination"
                    else error "Backup failed."; fi
                else error "tar is not installed."; fi
                pause ;;
            2) find "$BACKUP_BASE" -maxdepth 1 -type f -printf '%TY-%Tm-%Td %TH:%TM  %s bytes  %f\n' 2>/dev/null | sort -r; pause ;;
            3)
                ask_value "Archive path: " archive
                if [[ -f "$archive" ]]; then tar -tzf "$archive" >/dev/null && success "Archive integrity check passed." || error "Archive test failed."
                else error "Archive not found."; fi
                pause ;;
            4)
                ask_value "Archive path: " archive
                ask_value "Existing destination directory: " destination
                if [[ ! -f "$archive" || ! -d "$destination" ]]; then error "Archive or destination directory is invalid."
                elif confirm "Extract '$archive' into '$destination'?"; then
                    # Extract only into a user-selected existing directory.
                    tar --no-same-owner -xzf "$archive" -C "$destination" && success "Extraction finished." || error "Extraction failed."
                fi
                pause ;;
            5)
                ask_value "New backup directory: " destination
                if [[ -n "$destination" ]]; then mkdir -p "$destination" && BACKUP_BASE="$destination" && success "Backup directory changed for this run."; fi
                pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Security audit (read-only) ----------

security_audit() {
    draw_header
    section "READ-ONLY SECURITY AUDIT"
    printf '\nSSH configuration highlights:\n'
    if [[ -r /etc/ssh/sshd_config ]]; then
        grep -Ei '^[[:space:]]*(Port|PermitRootLogin|PasswordAuthentication|PubkeyAuthentication|PermitEmptyPasswords|AllowUsers|AllowGroups)' /etc/ssh/sshd_config | grep -v '^[[:space:]]*#' || echo "No explicit settings found in main config."
    else echo "sshd_config not readable."; fi

    printf '\nFirewall status:\n'
    if have ufw; then ufw status verbose 2>&1
    elif have firewall-cmd; then firewall-cmd --state 2>&1
    elif have nft; then nft list ruleset 2>/dev/null | head -n 100
    elif have iptables; then iptables -S 2>/dev/null | head -n 100
    else echo "No common firewall command found."; fi

    printf '\nListening TCP/UDP sockets:\n'
    ss -tulpen 2>/dev/null | head -n 100 || true

    printf '\nFailed login summary (where available):\n'
    if have lastb; then lastb -n 15 2>/dev/null || true; else echo "lastb unavailable."; fi

    printf '\nAutomatic security updates:\n'
    systemctl is-enabled unattended-upgrades 2>/dev/null || true
    systemctl is-active unattended-upgrades 2>/dev/null || true

    printf '\nPending package updates (read-only check):\n'
    if have apt; then apt list --upgradable 2>/dev/null | head -n 35
    elif have dnf; then dnf check-update 2>/dev/null | head -n 35
    elif have yum; then yum check-update 2>/dev/null | head -n 35
    else echo "Unknown package manager."; fi
    pause
}

# ---------- Maintenance ----------

maintenance_menu() {
    while true; do
        draw_header
        section "SYSTEM MAINTENANCE"
        cat <<'EOF'
 [1] Check package updates (read-only)
 [2] Update package lists
 [3] Upgrade packages
 [4] Check filesystem space
 [5] Check failed system units
 [6] Show reboot-required status
 [7] Clean package cache (destructive / frees cache)
 [8] Remove unused packages (review first)
 [0] Back
EOF
        read -rp "Select: " choice
        case "$choice" in
            1)
                if have apt; then apt list --upgradable 2>/dev/null
                elif have dnf; then dnf check-update || true
                elif have yum; then yum check-update || true
                else warn "No supported package manager found."; fi
                pause ;;
            2)
                need_root || { pause; continue; }
                if have apt; then safe_run apt update
                elif have dnf; then safe_run dnf makecache
                elif have yum; then safe_run yum makecache
                else warn "No supported package manager found."; fi
                pause ;;
            3)
                need_root || { pause; continue; }
                warn "Package upgrades can restart services or change installed software."
                if confirm "Proceed with package upgrade?"; then
                    if have apt; then safe_run apt upgrade
                    elif have dnf; then safe_run dnf upgrade
                    elif have yum; then safe_run yum update
                    else warn "No supported package manager found."; fi
                fi
                pause ;;
            4) df -hT; df -ih; pause ;;
            5) systemctl --failed 2>/dev/null || true; pause ;;
            6)
                if [[ -f /var/run/reboot-required ]]; then
                    warn "A reboot is required."
                    cat /var/run/reboot-required.pkgs 2>/dev/null || true
                else success "No reboot-required marker found."; fi
                pause ;;
            7)
                need_root || { pause; continue; }
                warn "This removes cached package files, not installed packages."
                if confirm "Clean package cache?"; then
                    if have apt; then safe_run apt clean
                    elif have dnf; then safe_run dnf clean all
                    elif have yum; then safe_run yum clean all
                    else warn "No supported package manager found."; fi
                fi
                pause ;;
            8)
                need_root || { pause; continue; }
                if have apt; then
                    echo "Packages apt proposes to remove:"
                    apt autoremove --dry-run
                    if confirm "Run apt autoremove now?"; then safe_run apt autoremove; fi
                else warn "This option is currently supported only on apt-based systems."; fi
                pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- User and process tools ----------

user_process_tools() {
    while true; do
        draw_header
        section "USERS & PROCESSES"
        cat <<'EOF'
 [1] Logged-in users
 [2] Local user accounts
 [3] Recent login history
 [4] Top processes
 [5] Search process by name
 [6] Show process details
 [7] Send signal to a process (advanced)
 [0] Back
EOF
        read -rp "Select: " choice
        local value pid
        case "$choice" in
            1) who; w; pause ;;
            2) awk -F: '$3 >= 1000 && $3 < 60000 {printf "%-24s UID=%s HOME=%s SHELL=%s\n",$1,$3,$6,$7}' /etc/passwd; pause ;;
            3) last -n 25 2>/dev/null || true; pause ;;
            4) ps aux --sort=-%cpu | head -n 20; pause ;;
            5)
                ask_value "Process name/search: " value
                [[ -n "$value" ]] && pgrep -af -- "$value" || true
                pause ;;
            6)
                ask_value "PID: " pid
                if [[ "$pid" =~ ^[0-9]+$ ]]; then
                    ps -fp "$pid"
                    if [[ -r "/proc/$pid/status" ]]; then grep -E '^(Name|State|Pid|PPid|Uid|Gid|Threads|VmRSS):' "/proc/$pid/status"; fi
                else error "Invalid PID."; fi
                pause ;;
            7)
                warn "Sending a signal can stop applications or services."
                ask_value "PID: " pid
                if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
                    echo "Available signals: TERM (15), HUP (1), INT (2), KILL (9)"
                    ask_value "Signal name/number [TERM]: " value
                    value="${value:-TERM}"
                    if confirm "Send signal $value to PID $pid?"; then
                        kill "-$value" "$pid" && success "Signal sent." || error "Signal failed."
                    fi
                else error "PID is invalid or not accessible."; fi
                pause ;;
            0) return ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Firewall status ----------

firewall_tools() {
    draw_header
    section "FIREWALL STATUS"
    if have ufw; then
        ufw status verbose
        echo
        echo "UFW application profiles:"
        ufw app list 2>/dev/null || true
    elif have firewall-cmd; then
        firewall-cmd --state
        firewall-cmd --list-all
    elif have nft; then
        nft list ruleset 2>/dev/null | head -n 160
    elif have iptables; then
        iptables -S 2>/dev/null
    else
        warn "No supported firewall utility found."
    fi
    printf '\nThis screen is read-only; it does not change firewall rules.\n'
    pause
}

# ---------- Quick diagnostics report ----------

diagnostic_report() {
    local report="$LOG_DIR/diagnostic-$(date +%Y%m%d-%H%M%S).txt"
    {
        echo "$APP_NAME diagnostic report"
        echo "Generated: $(date)"
        echo "Hostname: $(hostname -f 2>/dev/null || hostname)"
        echo "OS: $(detect_os)"
        echo "Kernel: $(uname -a)"
        echo
        echo "===== UPTIME ====="; uptime
        echo
        echo "===== CPU ====="; lscpu 2>/dev/null | head -n 35
        echo
        echo "===== MEMORY ====="; free -h 2>/dev/null
        echo
        echo "===== FILESYSTEMS ====="; df -hT 2>/dev/null
        echo
        echo "===== BLOCK DEVICES ====="; lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINTS,MODEL 2>/dev/null
        echo
        echo "===== IP ADDRESSES ====="; ip -br addr 2>/dev/null
        echo
        echo "===== ROUTES ====="; ip route 2>/dev/null
        echo
        echo "===== LISTENING SOCKETS ====="; ss -tulpen 2>/dev/null
        echo
        echo "===== FAILED SERVICES ====="; systemctl --failed --no-pager 2>/dev/null
        echo
        echo "===== TOP PROCESSES ====="; ps aux --sort=-%cpu 2>/dev/null | head -n 20
        if have docker; then
            echo
            echo "===== DOCKER CONTAINERS ====="; docker ps -a 2>&1
            echo
            echo "===== DOCKER DISK USAGE ====="; docker system df 2>&1
        fi
        if is_proxmox; then
            echo
            echo "===== PROXMOX VERSION ====="; pveversion -v 2>&1
            echo
            echo "===== PROXMOX VMS ====="; qm list 2>&1
            echo
            echo "===== PROXMOX CTS ====="; pct list 2>&1
            echo
            echo "===== PROXMOX STORAGE ====="; pvesm status 2>&1
        fi
    } > "$report" 2>&1
    success "Diagnostic report saved: $report"
    log "Generated diagnostic report: $report"
    if have less; then less "$report"; else cat "$report"; fi
    pause
}

# ---------- Package / dependency helper ----------

dependency_status() {
    draw_header
    section "DEPENDENCY STATUS"
    local tools=(ip ss lsblk df free ps systemctl journalctl curl wget tar gzip awk sed grep find sort du)
    for cmd in "${tools[@]}"; do
        if have "$cmd"; then printf ' %-16s %s\n' "$cmd" "available"
        else printf ' %-16s %s\n' "$cmd" "missing"; fi
    done
    printf '\nOptional tools:\n'
    local optional=(jq htop smartctl zpool pvesh docker nc traceroute tracepath lsof)
    for cmd in "${optional[@]}"; do
        if have "$cmd"; then printf ' %-16s %s\n' "$cmd" "available"
        else printf ' %-16s %s\n' "$cmd" "not installed"; fi
    done
    printf '\nThe toolkit does not install dependencies automatically.\n'
    pause
}

# ---------- Main menu ----------

main_menu() {
    while true; do
        draw_header
        dashboard
        cat <<'EOF'
 [1]  System information
 [2]  Resource monitor
 [3]  Live process monitor
 [4]  Storage manager
 [5]  Network diagnostics
 [6]  Docker manager
 [7]  Proxmox VE manager
 [8]  Service manager
 [9]  Log analyzer
 [10] Backup manager
 [11] Read-only security audit
 [12] System maintenance
 [13] Users & processes
 [14] Firewall status
 [15] Generate diagnostic report
 [16] Dependency status
 [17] View toolkit log
 [0]  Exit
EOF
        printf '\n'
        read -rp "Select an option: " choice
        case "$choice" in
            1) system_information ;;
            2) resource_monitor ;;
            3) live_monitor ;;
            4) storage_manager ;;
            5) network_diagnostics ;;
            6) docker_manager ;;
            7) proxmox_manager ;;
            8) service_manager ;;
            9) log_analyzer ;;
            10) backup_manager ;;
            11) security_audit ;;
            12) maintenance_menu ;;
            13) user_process_tools ;;
            14) firewall_tools ;;
            15) diagnostic_report ;;
            16) dependency_status ;;
            17) if have less; then less "$LOG_FILE"; else cat "$LOG_FILE"; fi; pause ;;
            0) echo "Exiting $APP_NAME."; exit 0 ;;
            *) warn "Invalid selection."; sleep 1 ;;
        esac
    done
}

# ---------- Entry point ----------

if [[ "${1:-}" == "--version" || "${1:-}" == "-v" ]]; then
    echo "$APP_NAME $APP_VERSION"
    exit 0
fi

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    cat <<EOF
$APP_NAME v$APP_VERSION

Usage:
  ./$APP_COMMAND           Open interactive menu
  ./$APP_COMMAND --help    Show this help
  ./$APP_COMMAND --version Show version

Optional install:
  sudo install -m 0755 "$APP_COMMAND" /usr/local/bin/kst
  sudo kst

The toolkit is read-only by default. Actions that modify the system
ask for confirmation. It does not install packages automatically.
EOF
    exit 0
fi

log "Toolkit started by user=$(id -un), args=$*"
main_menu
