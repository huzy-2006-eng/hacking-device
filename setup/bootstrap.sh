#!/bin/bash
# Master bootstrap. Run once, from inside the pentest-dropbox folder,
# after you've copied/cloned the whole project onto the Pi:
#
#   cd pentest-dropbox
#   chmod +x setup/bootstrap.sh
#   sudo ./setup/bootstrap.sh
#
# Installs nmap + Python deps, sets up a venv, and installs the systemd
# services for the dashboard and the periodic scan timer.
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "Run this with sudo." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ORCH_DIR="$PROJECT_DIR/orchestrator"

echo "==> Project directory: $PROJECT_DIR"

echo "==> Installing system packages (nmap, python3-venv, ufw)"
apt-get update -qq
apt-get install -y nmap python3-venv python3-pip ufw

echo "==> Creating Python virtual environment"
python3 -m venv "$ORCH_DIR/venv"
"$ORCH_DIR/venv/bin/pip" install --quiet -r "$ORCH_DIR/requirements.txt"

echo "==> Installing systemd services"
sed "s#__PROJECT_DIR__#$PROJECT_DIR#g; s#__VENV_PY__#$ORCH_DIR/venv/bin/python3#g" \
  "$PROJECT_DIR/systemd/dropbox-dashboard.service" > /etc/systemd/system/dropbox-dashboard.service
sed "s#__PROJECT_DIR__#$PROJECT_DIR#g; s#__VENV_PY__#$ORCH_DIR/venv/bin/python3#g" \
  "$PROJECT_DIR/systemd/dropbox-scan.service" > /etc/systemd/system/dropbox-scan.service
cp "$PROJECT_DIR/systemd/dropbox-scan.timer" /etc/systemd/system/dropbox-scan.timer

systemctl daemon-reload
systemctl enable --now dropbox-dashboard.service
systemctl enable --now dropbox-scan.timer

echo
echo "==> Done. Dashboard service status:"
systemctl --no-pager status dropbox-dashboard.service || true

echo
echo "Still to do if you haven't already:"
echo "  1. setup/02_gadget_mode/setup_g_ether.sh   (USB gadget mode)"
echo "  2. setup/03_tailscale/install_tailscale.sh <authkey>   (remote access)"
echo "  3. setup/03_tailscale/firewall.sh   (lock dashboard to wlan0/tailscale0)"
echo
echo "Once Tailscale is up: http://dropbox:5000"
