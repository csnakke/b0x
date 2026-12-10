#!/usr/bin/env bash
#
# b0x installer
#
# One-liner (from GitHub):
#   curl -fsSL https://raw.githubusercontent.com/csnakke/b0x/main/install.sh | bash
#
# Or from a local clone:
#   bash install.sh
#
# Everything lives inside main(), called on the last line, so bash reads the whole
# script before running anything. Without that, a command that reads stdin while
# the script is piped in from curl would swallow the rest of the script.

set -uo pipefail

B0X_REPO="${B0X_REPO:-csnakke/b0x}"
B0X_BRANCH="${B0X_BRANCH:-main}"

# Run-once counter, stored system-wide (root-owned) so it survives re-clones and the curl one-liner.
B0X_COUNTER="/var/lib/b0x/install.count"

FAILED=()

info() { printf '\n\033[1;32m[+] %s\033[0m\n' "$*"; }
warn() { printf '\n\033[1;33m[!] %s\033[0m\n' "$*"; }

# Run one step; record a failure and keep going instead of aborting the whole run.
step() {
    local name="$1"; shift
    info "$name"
    if ! "$@" </dev/null; then
        warn "FAILED: $name"
        FAILED+=("$name")
    fi
}

# Find the repo files: use this checkout if we're in one, otherwise download it.
get_repo_dir() {
    local self_dir=""
    if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
        self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    fi

    if [[ -n "$self_dir" && -d "$self_dir/installations" ]]; then
        REPO_DIR="$self_dir"
        return
    fi

    WORK_DIR="$(mktemp -d)"
    info "Downloading $B0X_REPO ($B0X_BRANCH)"
    curl -fsSL "https://github.com/$B0X_REPO/archive/refs/heads/$B0X_BRANCH.tar.gz" \
        | tar -xz -C "$WORK_DIR" --strip-components=1 \
        || { warn "Could not download $B0X_REPO"; exit 1; }
    REPO_DIR="$WORK_DIR"
}

# Block if install.sh has already run on this system.
check_counter() {
    local count=0
    [[ -r "$B0X_COUNTER" ]] && count="$(head -n 1 "$B0X_COUNTER" 2>/dev/null)"
    [[ "$count" =~ ^[0-9]+$ ]] || count=0
    if ((count >= 1)); then
        printf '\n\033[1;31m[x] b0x install has already run on this system (run count: %s).\033[0m\n' "$count" >&2
        sed -n '2,$p' "$B0X_COUNTER" | sed 's/^/    /' >&2
        printf '    To allow another run: sudo rm %s\n' "$B0X_COUNTER" >&2
        exit 1
    fi
}

# Record this run: line 1 is the count, the rest is who/when.
bump_counter() {
    local count=0
    [[ -r "$B0X_COUNTER" ]] && count="$(head -n 1 "$B0X_COUNTER" 2>/dev/null)"
    [[ "$count" =~ ^[0-9]+$ ]] || count=0
    sudo mkdir -p "$(dirname "$B0X_COUNTER")" &&
    printf '%s\nlast run: %s by %s\n' "$((count + 1))" "$(date '+%Y-%m-%d %H:%M:%S')" "$USER" \
        | sudo tee "$B0X_COUNTER" >/dev/null &&
    sudo chmod 644 "$B0X_COUNTER"
}

# Copy a file into place, backing up whatever was there.
place_file() {
    local src="$1" dest="$2"
    if [[ -e "$dest" ]] && ! cmp -s "$src" "$dest"; then
        cp -a "$dest" "$dest.bak.$(date +%Y%m%d%H%M%S)"
    fi
    cp -f "$src" "$dest"
}

install_profile() {
    place_file "$REPO_DIR/installations/profile" "$HOME/.profile" || return 1

    local rc="$HOME/.$(basename "${SHELL:-bash}")rc"
    local line='[ -f "$HOME/.profile" ] && . "$HOME/.profile"'
    touch "$rc"
    if ! grep -qxF "$line" "$rc"; then
        printf '\n# b0x\n%s\n' "$line" >> "$rc"
        echo "Added .profile source line to $rc"
    else
        echo "$rc already sources .profile"
    fi
}

install_uv()     { curl -LsSf https://astral.sh/uv/install.sh | sh; }
install_getnf()  { curl -fsSL https://raw.githubusercontent.com/getnf/getnf/main/install.sh | bash; }

main() {
    if [[ $EUID -eq 0 ]]; then
        warn "Run this as your normal user, not root. It uses sudo where needed."
        exit 1
    fi

    check_counter

    # Ask for the sudo password once, then keep it fresh for the whole run.
    sudo -v || exit 1
    while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &
    local keepalive=$!
    trap 'kill $keepalive 2>/dev/null; [[ -n "${WORK_DIR:-}" ]] && rm -rf "$WORK_DIR"' EXIT

    get_repo_dir
    local d="$REPO_DIR/installations"

    # Count the run only once the repo files are in hand, so a failed download doesn't lock out a retry.
    # From here on, an interrupted or failed run still blocks re-runs.
    bump_counter || { warn "Could not write $B0X_COUNTER"; exit 1; }

    # Scripts like go.sh download into the current folder, so work from a temp dir.
    local run_dir; run_dir="$(mktemp -d)"
    cd "$run_dir" || exit 1

    step "System Update (1/3)"   bash "$d/sysupdate.sh"
    step "System Update (2/3)"   bash "$d/sysupdate.sh"
    step "System Update (3/3)"   bash "$d/sysupdate.sh"
    step "VM Guest Drivers"      sudo env B0X_INSTALL=1 bash "$d/install-vmdrivers.sh"
    step "Pre-Requisites"        bash "$d/install-prereqs.sh"
    step "Docker"                sudo bash "$d/docker.sh"
    step "Samba Shared Drive"    bash "$d/smb.sh"
    step "NVM + Node LTS"        bash "$d/nvm.sh"
    step "Go"                    bash "$d/go.sh"
    step "vimrc -> ~/.vimrc"     place_file "$d/vimrc" "$HOME/.vimrc"
    step "profile -> ~/.profile" install_profile
    step "UV"                    install_uv
    step "Nerd Fonts (getnf)"    install_getnf

    cd "$HOME" && rm -rf "$run_dir"

    echo
    if ((${#FAILED[@]})); then
        warn "Finished with ${#FAILED[@]} failed step(s):"
        printf '    - %s\n' "${FAILED[@]}"
    else
        info "All steps finished."
    fi
    info "REBOOT YOUR MACHINE"
}

main "$@"
