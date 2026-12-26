"""
app.py - Flask dashboard for the pentest drop-box.

Binds on 0.0.0.0, but setup/03_tailscale/firewall.sh blocks port 5000 on
usb0 at the firewall level - so whatever the Pi is physically plugged
into over USB can never reach this dashboard. Only wlan0/tailscale0 can.
"""
import json
import threading
from pathlib import Path

from flask import Flask, jsonify, render_template

import scanner

app = Flask(__name__)

LOOT_DIR = Path(__file__).parent / "loot"
_scan_lock = threading.Lock()
_scan_in_progress = False


def _background_scan():
    global _scan_in_progress
    try:
        scanner.run_scan()
    finally:
        with _scan_lock:
            _scan_in_progress = False


@app.route("/")
def dashboard():
    return render_template("dashboard.html")


@app.route("/api/status")
def api_status():
    active = scanner.get_active_interfaces()
    latest_path = LOOT_DIR / "latest.json"
    last_scan_time = None
    if latest_path.exists():
        last_scan_time = json.loads(latest_path.read_text()).get("timestamp")
    return jsonify({
        "interfaces": active,
        "last_scan_time": last_scan_time,
        "scan_in_progress": _scan_in_progress,
    })


@app.route("/api/latest")
def api_latest():
    latest_path = LOOT_DIR / "latest.json"
    if not latest_path.exists():
        return jsonify({"timestamp": None, "interfaces": {}})
    return jsonify(json.loads(latest_path.read_text()))


@app.route("/api/scan", methods=["POST"])
def api_scan():
    global _scan_in_progress
    with _scan_lock:
        if _scan_in_progress:
            return jsonify({"started": False, "reason": "scan already running"}), 409
        _scan_in_progress = True
    threading.Thread(target=_background_scan, daemon=True).start()
    return jsonify({"started": True})


@app.route("/api/loot")
def api_loot():
    files = sorted((f.name for f in LOOT_DIR.glob("scan_*.json")), reverse=True)
    return jsonify(files)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
