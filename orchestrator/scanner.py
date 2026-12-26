"""
scanner.py - interface detection + nmap scanning for the pentest drop-box.

Runs standalone (for the systemd timer) or imported by app.py so the
dashboard's "Scan now" button can trigger a scan on demand.

Deliberately restricted to a fixed interface whitelist (KNOWN_INTERFACES)
rather than scanning "whatever ip addr shows" - never scan an interface
this project doesn't explicitly expect.
"""
import ipaddress
import json
import subprocess
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from pathlib import Path

LOOT_DIR = Path(__file__).parent / "loot"
LOOT_DIR.mkdir(exist_ok=True)

KNOWN_INTERFACES = ["eth0", "wlan0", "usb0"]

# Keep scans fast on a single-core, 512MB Pi Zero W.
TOP_PORTS = 100
NMAP_TIMEOUT_SECONDS = 300


def get_active_interfaces():
    """Return {iface: {"ip": ..., "cidr": "a.b.c.d/nn"}} for interfaces in
    KNOWN_INTERFACES that are up and hold an IPv4 address.
    """
    result = subprocess.run(
        ["ip", "-4", "-o", "addr", "show"],
        capture_output=True, text=True, check=True, timeout=10,
    )
    active = {}
    for line in result.stdout.splitlines():
        # e.g. "3: wlan0    inet 192.168.1.42/24 brd 192.168.1.255 ..."
        parts = line.split()
        if len(parts) < 4:
            continue
        iface = parts[1]
        if iface not in KNOWN_INTERFACES:
            continue
        cidr = parts[3]
        active[iface] = {"ip": cidr.split("/")[0], "cidr": cidr}
    return active


def _subnet_from_cidr(cidr):
    """'192.168.1.42/24' -> '192.168.1.0/24', for nmap host discovery."""
    return str(ipaddress.ip_interface(cidr).network)


def _run_nmap(args, timeout=NMAP_TIMEOUT_SECONDS):
    result = subprocess.run(
        ["nmap", *args, "-oX", "-"],
        capture_output=True, text=True, timeout=timeout,
    )
    return ET.fromstring(result.stdout) if result.stdout.strip() else None


def _parse_hosts(nmap_xml_root):
    hosts = []
    if nmap_xml_root is None:
        return hosts
    for host_el in nmap_xml_root.findall("host"):
        status = host_el.find("status")
        if status is None or status.get("state") != "up":
            continue
        addr_el = host_el.find("address[@addrtype='ipv4']")
        mac_el = host_el.find("address[@addrtype='mac']")
        hostname_el = host_el.find("hostnames/hostname")

        ports = []
        for port_el in host_el.findall("ports/port"):
            state_el = port_el.find("state")
            if state_el is None or state_el.get("state") != "open":
                continue
            service_el = port_el.find("service")
            ports.append({
                "port": int(port_el.get("portid")),
                "protocol": port_el.get("protocol"),
                "service": service_el.get("name") if service_el is not None else None,
                "product": service_el.get("product") if service_el is not None else None,
                "version": service_el.get("version") if service_el is not None else None,
            })

        hosts.append({
            "ip": addr_el.get("addr") if addr_el is not None else None,
            "mac": mac_el.get("addr") if mac_el is not None else None,
            "mac_vendor": mac_el.get("vendor") if mac_el is not None else None,
            "hostname": hostname_el.get("name") if hostname_el is not None else None,
            "ports": ports,
        })
    return hosts


def scan_interface(iface, info):
    subnet = _subnet_from_cidr(info["cidr"])

    # Step 1: fast ping-scan host discovery, no ports yet.
    discovery_xml = _run_nmap(["-sn", subnet], timeout=60)
    live_hosts = _parse_hosts(discovery_xml)
    live_ips = [h["ip"] for h in live_hosts if h["ip"] and h["ip"] != info["ip"]]

    if not live_ips:
        return {"interface": iface, "subnet": subnet, "hosts": []}

    # Step 2: service/version enumeration, only against hosts actually
    # found, only the top N ports - this is what keeps a scan workable on
    # a Pi Zero's single core instead of taking all night.
    enum_xml = _run_nmap(["-sV", f"--top-ports={TOP_PORTS}", *live_ips])
    detailed_hosts = _parse_hosts(enum_xml)

    return {"interface": iface, "subnet": subnet, "hosts": detailed_hosts}


def run_scan():
    """Scan every active known interface, save loot, return the results."""
    timestamp = datetime.now(timezone.utc).isoformat()
    active = get_active_interfaces()

    results = {"timestamp": timestamp, "interfaces": {}}
    for iface, info in active.items():
        try:
            results["interfaces"][iface] = scan_interface(iface, info)
        except subprocess.TimeoutExpired:
            results["interfaces"][iface] = {"interface": iface, "error": "scan timed out"}

    safe_ts = timestamp.replace(":", "-")
    (LOOT_DIR / f"scan_{safe_ts}.json").write_text(json.dumps(results, indent=2))
    (LOOT_DIR / "latest.json").write_text(json.dumps(results, indent=2))
    return results


if __name__ == "__main__":
    print(json.dumps(run_scan(), indent=2))
