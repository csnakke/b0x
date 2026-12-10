#! /bin/bash

# Run apt-get as root with no prompts: no debconf questions, keep existing config files on upgrade,
# and let needrestart restart services itself instead of asking. ("sudo env" because sudo drops VAR=... set before it.)
apt_get()
{
    sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a \
        apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}

printf "[+] Updating the System\n\n"
apt_get clean
apt_get autoclean
apt_get remove -y
apt_get autoremove -y
apt_get update
apt_get upgrade -y
apt_get dist-upgrade -y
apt_get install build-essential -y
apt_get install linux-headers-$(uname -r) -y
printf "\n\n[+] Updated the System\n\n"
