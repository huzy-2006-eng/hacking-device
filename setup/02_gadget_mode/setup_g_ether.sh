#!/bin/bash
# Phase 1: enable USB Ethernet gadget mode (g_ether) on Raspberry Pi Zero W.
# Run with: sudo ./setup_g_ether.sh
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "Run this with sudo." >&2
  exit 1
fi

# Raspberry Pi OS Bookworm (current) keeps the boot partition at
# /boot/firmware; older releases used /boot directly. Handle both.
if [ -d /boot/firmware ]; then
  BOOT=/boot/firmware
else
  BOOT=/boot
fi

CONFIG="$BOOT/config.txt"
CMDLINE="$BOOT/cmdline.txt"

echo "==> Using boot partition at $BOOT"

# 1. Enable the dwc2 overlay (puts the USB controller in peripheral mode)
if ! grep -q "^dtoverlay=dwc2" "$CONFIG"; then
  echo "==> Adding dtoverlay=dwc2 to $CONFIG"
  echo "dtoverlay=dwc2" >> "$CONFIG"
else
  echo "==> dwc2 overlay already present, skipping"
fi

# 2. Load g_ether at boot, right after rootwait, on the same line
if ! grep -q "modules-load=dwc2,g_ether" "$CMDLINE"; then
  echo "==> Patching $CMDLINE to load dwc2 + g_ether modules at boot"
  sed -i 's/\brootwait\b/rootwait modules-load=dwc2,g_ether/' "$CMDLINE"
else
  echo "==> cmdline.txt already patched, skipping"
fi

# 3. Install NetworkManager (default on Bookworm) + dnsmasq for the
#    target-facing DHCP service
echo "==> Installing dnsmasq"
apt-get update -qq
apt-get install -y dnsmasq

# 4. Give usb0 a fixed address via NetworkManager. This profile sits
#    inactive until the usb0 interface actually exists (after reboot),
#    then NetworkManager applies it automatically.
echo "==> Creating usb0 static-IP connection profile"
nmcli connection delete usb0-gadget 2>/dev/null || true
nmcli connection add type ethernet ifname usb0 con-name usb0-gadget \
  ipv4.addresses 192.168.7.1/24 ipv4.method manual ipv6.method disabled

# 5. dnsmasq scoped ONLY to usb0 — never touch wlan0's DHCP
echo "==> Writing /etc/dnsmasq.d/usb0.conf"
cat > /etc/dnsmasq.d/usb0.conf <<'EOF'
interface=usb0
bind-interfaces
dhcp-range=192.168.7.2,192.168.7.10,255.255.255.0,1h
EOF

systemctl enable dnsmasq
systemctl restart dnsmasq

echo
echo "==> Done. Reboot now for g_ether to take effect:"
echo "    sudo reboot"
echo
echo "After reboot, plug the Pi into a laptop's USB data port and check"
echo "setup/02_gadget_mode/README.md to verify the link."
