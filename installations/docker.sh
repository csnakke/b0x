#!/usr/bin/env bash
#
# Install Docker on Ubuntu, Debian or Kali (and Ubuntu/Debian-based distros).
#   Ubuntu / Debian: Docker's official repo (docker-ce + compose and buildx plugins)
#   Kali:            Kali's own packages (docker.io, docker-compose, docker-buildx)
#
# Usage: sudo bash docker.sh

set -euo pipefail

# Must run as root
if [[ $EUID -ne 0 ]]; then
    echo "Usage: sudo $0"
    exit 1
fi

source /etc/os-release

echo "Detected OS: $PRETTY_NAME"

export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a   # restart services without asking

# The real user (not root) who should be able to run docker without sudo
TARGET_USER="${SUDO_USER:-}"

# Work out which install method to use. Ubuntu/Debian derivatives (Mint, Pop!_OS, ...) are matched via ID_LIKE.
if [[ "$ID" == "kali" ]]; then
    METHOD=kali
elif [[ "$ID" == "ubuntu" || " ${ID_LIKE:-} " == *" ubuntu "* ]]; then
    METHOD=repo
    REPO_OS=ubuntu
    REPO_CODENAME="${UBUNTU_CODENAME:-$VERSION_CODENAME}"
elif [[ "$ID" == "debian" || " ${ID_LIKE:-} " == *" debian "* ]]; then
    METHOD=repo
    REPO_OS=debian
    REPO_CODENAME="${VERSION_CODENAME:-}"
else
    echo "Unsupported distribution: $ID"
    exit 1
fi

if [[ "$METHOD" == "repo" && -z "${REPO_CODENAME:-}" ]]; then
    echo "Could not work out the release codename for $PRETTY_NAME"
    exit 1
fi

# Common dependencies
apt-get update
apt-get install -y ca-certificates curl

case "$METHOD" in

    kali)
        echo "Installing Docker for Kali Linux..."

        apt-get install -y docker.io docker-compose
        # buildx is a separate package; don't fail the whole install if it's missing
        apt-get install -y docker-buildx || echo "[!] docker-buildx not available, skipping"
        ;;

    repo)
        echo "Installing Docker for $REPO_OS ($REPO_CODENAME) from Docker's repository..."

        # Remove distro Docker packages that conflict with docker-ce / containerd.io
        conflicts=()
        for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
            if dpkg -s "$pkg" >/dev/null 2>&1; then
                conflicts+=("$pkg")
            fi
        done
        if ((${#conflicts[@]})); then
            echo "Removing conflicting packages: ${conflicts[*]}"
            apt-get remove -y "${conflicts[@]}"
        fi

        install -m 0755 -d /etc/apt/keyrings

        curl -fsSL "https://download.docker.com/linux/$REPO_OS/gpg" \
            -o /etc/apt/keyrings/docker.asc

        chmod a+r /etc/apt/keyrings/docker.asc

        cat > /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/$REPO_OS
Suites: $REPO_CODENAME
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

        if ! apt-get update; then
            echo "[!] apt-get update failed. Docker may not publish packages for '$REPO_CODENAME' yet."
            exit 1
        fi

        apt-get install -y \
            docker-ce \
            docker-ce-cli \
            containerd.io \
            docker-buildx-plugin \
            docker-compose-plugin
        ;;

esac

systemctl enable --now docker

# Let the real user run docker without sudo (takes effect after logging out and back in)
if [[ -n "$TARGET_USER" && "$TARGET_USER" != "root" ]]; then
    usermod -aG docker "$TARGET_USER"
    echo "Added $TARGET_USER to the docker group (log out and back in, or reboot, to use it)"
fi

echo
echo "=================================="
echo "Docker installation completed!"
echo "=================================="

# Version checks are informational only; a missing plugin shouldn't fail the install
docker --version || true
docker compose version 2>/dev/null || docker-compose version 2>/dev/null || echo "[!] Docker Compose not found"
docker buildx version 2>/dev/null || echo "[!] Docker Buildx not found"

echo
echo "Docker service status:"
systemctl is-active docker || true

echo
echo "Testing Docker installation..."
if ! docker run --rm hello-world; then
    echo "[!] hello-world test failed (needs internet to pull the image). Docker itself is installed."
fi
