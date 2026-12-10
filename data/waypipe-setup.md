# Waypipe SSH Commands

* This is `X11` forwarding for `Wayland`

```bash
# From SSH Client
# ================

waypipe ssh user@remote-ip gnome-calculator

waypipe --compress=none ssh -p 3333 user@remote-ip
waypipe --compress=lz4 ssh -p 3333 user@remote-ip

waypipe --no-gpu ssh -p 3333 user@remote-ip

# From SSH Server
# ================

# SSH Config Settings
vim /etc/ssh/sshd_config
  Port 3333
  AllowTcpForwarding yes

# UFW Rule:
sudo ufw allow proto tcp from 0.0.0.0/0 to any port 3333
```
