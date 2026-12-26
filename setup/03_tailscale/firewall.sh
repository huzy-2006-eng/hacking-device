#!/bin/bash
# Phase 2b: firewall rules that keep the dashboard hidden from usb0.
# Run with: sudo ./firewall.sh
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "Run this with sudo." >&2
  exit 1
fi

echo "==> Installing ufw"
apt-get update -qq
apt-get install -y ufw

echo "==> Resetting firewall to a known state"
ufw --force reset

echo "==> Default deny incoming, allow outgoing"
ufw default deny incoming
ufw default allow outgoing

echo "==> SSH allowed on wlan0, tailscale0, and usb0 (handy for debugging)"
ufw allow in on wlan0 to any port 22 proto tcp
ufw allow in on tailscale0 to any port 22 proto tcp
ufw allow in on usb0 to any port 22 proto tcp

echo "==> Dashboard (port 5000) allowed ONLY on wlan0 and tailscale0"
ufw allow in on wlan0 to any port 5000 proto tcp
ufw allow in on tailscale0 to any port 5000 proto tcp
# Deliberately no rule for usb0 + port 5000: whatever the Pi is plugged
# into over USB can never reach the dashboard.

echo "==> Enabling firewall"
ufw --force enable

echo
echo "==> Current rules:"
ufw status verbose
