#!/bin/bash
# Phase 2a: install Tailscale and join the tailnet on boot.
# Run with: sudo ./install_tailscale.sh <auth-key>
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "Run this with sudo." >&2
  exit 1
fi

if [ $# -lt 1 ]; then
  echo "Usage: sudo ./install_tailscale.sh <tailscale-auth-key>"
  echo "Generate one at https://login.tailscale.com/admin/settings/keys"
  exit 1
fi

AUTHKEY="$1"

echo "==> Installing Tailscale"
curl -fsSL https://tailscale.com/install.sh | sh

echo "==> Enabling tailscaled to start on boot"
systemctl enable --now tailscaled

echo "==> Joining your tailnet as 'dropbox'"
tailscale up --authkey="$AUTHKEY" --hostname=dropbox --ssh

echo
echo "==> Connected. Tailscale IPv4 address:"
tailscale ip -4
echo
echo "Reach this Pi from any device on your tailnet via that IP, or via"
echo "MagicDNS at: dropbox"
