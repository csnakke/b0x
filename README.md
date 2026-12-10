# Installation Instructions

* Install from Kali NetInstaller / Debian Desktop / Ubuntu Desktop

## One-liner

Run as your normal user (not root). It asks for your sudo password once.

```bash
curl -fsSL https://raw.githubusercontent.com/csnakke/b0x/main/install.sh | bash
```

It runs, in order: `sysupdate.sh` (3x), `install-vmdrivers.sh`, `install-prereqs.sh`, `docker.sh`, `smb.sh`, `nvm.sh`, `go.sh`, copies `vimrc` to `~/.vimrc` and `profile` to `~/.profile` (sourced from your shell's rc file), then installs uv and getnf. Existing `~/.vimrc` / `~/.profile` are backed up as `*.bak.<timestamp>`. A failed step doesn't stop the rest; failures are listed at the end.

From a local clone: `bash install.sh`

> **Note:** The repository must be **public** for the one-liner to work. It downloads `install.sh` and the repo files from GitHub without logging in, so a private repo returns "not found".

### Run once only

`install.sh` runs only once per system. The first run records itself in `/var/lib/b0x/install.count`, and any later run (one-liner or local) stops with an error. A failed download doesn't count, so you can simply retry that.

To allow another run, delete the counter:

```bash
sudo rm /var/lib/b0x/install.count
```

## System Update and Upgrade

```bash
tput clear reset
printf "[+] Updating the System\n\n"
sudo apt-get clean
sudo apt-get autoclean
sudo apt-get remove
sudo apt-get autoremove
sudo apt-get update
sudo apt-get upgrade -y
sudo apt-get dist-upgrade -y
sudo apt-get install build-essential -y
sudo apt-get install linux-headers-$(uname -r) -y
printf "\n\n[+] Updated the System\n\n"
```

## Install Pre-requisites

```bash
mkdir -p $HOME/.local/bin
mkdir -p $HOME/.local/tools

printf "[+] Installing Pre-requisites\n"
sudo apt-get install -y net-tools wget iputils-ping curl vim tmux git unzip bat
sudo apt-get install -y eza lolcat openssh-server jq snapd xclip samba
sudo apt-get install -y fastfetch btop zoxide fzf ripgrep fd-find python3-rich

tput clear reset
printf "\n[+] REBOOT YOUR MACHINE\n"
```

## Install Docker

Ubuntu / Debian (and derivatives) get Docker's official packages; Kali gets Kali's own `docker.io` packages.

```bash
sudo bash installations/docker.sh
```

## Python UV Installation

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

## Install Nerd Fonts

`curl -fsSL https://raw.githubusercontent.com/getnf/getnf/main/install.sh | bash`
