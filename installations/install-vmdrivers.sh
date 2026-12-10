#!/usr/bin/env bash

set -euo pipefail

# Check root privileges
if [[ $EUID -ne 0 ]]; then
    echo "Need SUDO: sudo $0"
    exit 1
fi

# Check OS
if [[ ! -f /etc/os-release ]]; then
    echo "Unsupported OS"
    exit 1
fi

source /etc/os-release

# Ubuntu, Debian, Kali, and anything built on them (ID_LIKE lists the parent distro, e.g. Kali: ID_LIKE=debian)
case " ${ID:-} ${ID_LIKE:-} " in
    *" ubuntu "*|*" debian "*|*" kali "*) ;;
    *)
        echo "This script supports Ubuntu/Debian/Kali (and their derivatives) only. Detected: ${PRETTY_NAME:-${ID:-unknown}}"
        exit 1
        ;;
esac

# Is this a desktop system? Don't rely on DISPLAY/WAYLAND_DISPLAY alone: sudo usually drops them,
# and they're unset over SSH even on a desktop VM. Check how the system boots instead.
has_desktop() {
    [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]] && return 0
    [[ "$(systemctl get-default 2>/dev/null)" == "graphical.target" ]] && return 0
    [[ -s /etc/X11/default-display-manager ]] && return 0
    return 1
}

if has_desktop; then
    echo "Desktop environment detected: installing desktop integration (clipboard, display resize)"
    DESKTOP=1
else
    echo "No desktop detected: skipping desktop integration packages"
    DESKTOP=0
fi

# Detect hypervisor
HYPERVISOR=$(systemd-detect-virt --vm 2>/dev/null || true)

echo "Detected hypervisor: ${HYPERVISOR:-unknown}"

# Install common package metadata
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a   # restart services without asking
apt-get update

case "$HYPERVISOR" in

    kvm|qemu)
        echo "Installing QEMU/KVM guest tools..."

        apt-get install -y qemu-guest-agent

        # SPICE integration (clipboard/display)
        if (( DESKTOP )); then
            apt-get install -y spice-vdagent
        fi

        systemctl enable --now qemu-guest-agent
        ;;

    vmware)
        echo "Installing VMware guest tools..."

        apt-get install -y open-vm-tools

        # Desktop integration
        if (( DESKTOP )); then
            apt-get install -y open-vm-tools-desktop
        fi

        systemctl enable --now open-vm-tools
        ;;

    oracle)
        echo "Installing VirtualBox guest tools..."

        apt-get install -y virtualbox-guest-utils

        # Desktop integration (clipboard, display resize)
        if (( DESKTOP )); then
            apt-get install -y virtualbox-guest-x11
        fi
        ;;

    none)
        echo "Bare metal detected. No guest tools required."
        exit 0
        ;;

    *)
        echo "Unsupported or unknown hypervisor: $HYPERVISOR"
        exit 1
        ;;
esac

echo
echo "=================================="
echo "[+] INSTALLED - VM Guest Tools"
echo "Hypervisor: $HYPERVISOR"
echo "=================================="

echo
echo "Installed Guest Packages:"
dpkg -l | grep -E \
    'qemu-guest-agent|spice-vdagent|open-vm-tools|virtualbox-guest' \
    || true

# install.sh sets B0X_INSTALL=1 and asks for a reboot once at the very end; only nag when run on its own
if [[ -z "${B0X_INSTALL:-}" ]]; then
    echo
    printf "\n[+] REBOOT THE SYSTEM\n"
fi
