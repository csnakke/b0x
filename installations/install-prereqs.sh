#! /bin/bash

# Run apt-get as root with no prompts: no debconf questions, keep existing config files on upgrade,
# and let needrestart restart services itself instead of asking. ("sudo env" because sudo drops VAR=... set before it.)
apt_get()
{
    sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a \
        apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}

mkdir -p $HOME/.local/bin
mkdir -p $HOME/.local/tools

printf "[+] Installing Pre-requisites\n"
apt_get install -y net-tools wget iputils-ping curl vim tmux git unzip bat
apt_get install -y eza lolcat openssh-server jq snapd xclip samba
apt_get install -y fastfetch btop zoxide fzf ripgrep fd-find python3-rich
printf "\n[+] Installed Pre-requisites\n"
