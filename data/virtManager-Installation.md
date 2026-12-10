# Virt-Manager Installation

```bash
sudo apt-get update
sudo apt-get install -y virt-manager cpu-checker qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils

sudo kvm-ok
# // OUTPUT
# INFO: /dev/kvm exists
# KVM acceleration can be used
# This confirms all good

sudo adduser `id -un` libvirt
sudo adduser `id -un` kvm

NOTE: Only for MACBook Fresh Installation -> Connect to LAN -> apt-update -> get-apple-firmware -> To install Wifi drivers
```
