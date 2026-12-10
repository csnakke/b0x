#! /bin/bash

# Run apt-get as root with no prompts: no debconf questions, keep existing config files on upgrade,
# and let needrestart restart services itself instead of asking. ("sudo env" because sudo drops VAR=... set before it.)
apt_get()
{
    sudo env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a \
        apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}

printf "[+] Enabling Shared Drive - SharedDrive\n"
apt_get install -y samba
mkdir -p "$HOME/SharedDrive"
printf "$USER\n$USER\n" | sudo smbpasswd -s -a "$USER"

printf '[SharedDrive]\n' | sudo tee -a /etc/samba/smb.conf
printf '\tcomment = Shared Files for Host\n' | sudo tee -a /etc/samba/smb.conf
printf "\tpath = $HOME/SharedDrive\n" | sudo tee -a /etc/samba/smb.conf
printf '\tbrowseable = yes\n' | sudo tee -a /etc/samba/smb.conf
printf '\tread only = no\n' | sudo tee -a /etc/samba/smb.conf
printf '\tguest ok = no\n' | sudo tee -a /etc/samba/smb.conf
printf "\tvalid users = $USER \n" | sudo tee -a /etc/samba/smb.conf
printf '\tcreate mask = 0777\n' | sudo tee -a /etc/samba/smb.conf
printf '\tdirectory mask = 0777\n' | sudo tee -a /etc/samba/smb.conf

sudo systemctl restart smbd.service
sudo systemctl enable smbd.service
sudo systemctl status --no-pager smbd.service

# Main interface = the one carrying the default route; fall back to the first non-loopback interface with an IPv4 address.
iface=$(ip -4 route show default 2>/dev/null | awk '{for (i=1;i<NF;i++) if ($i=="dev") {print $(i+1); exit}}')
if [[ -z "$iface" ]]; then
    iface=$(ip -4 -o addr show scope global 2>/dev/null | awk '{print $2; exit}')
fi

ethIP=$(ip -4 -o addr show dev "$iface" 2>/dev/null | awk '{split($4, a, "/"); print a[1]; exit}')
printf "\n\n[+] Interface: %s\n" "${iface:-unknown}"
printf "[+] Connect: smb://%s/SharedDrive\n" "${ethIP:-<VM-IP>}"
