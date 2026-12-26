# Pentest Drop-Box (Raspberry Pi Zero W)

Multi-mode automated pentest drop-box. Plug it into a target machine over
USB, and/or drop it on a target network's WiFi — it auto-connects home over
Tailscale, scans whatever it can see, and serves the results on a dashboard
only *you* can reach.

**Only ever deploy this on networks/machines you own or have written
permission to test.**

## Screenshots

| Dashboard (mobile) | Dashboard (desktop) |
|---|---|
| ![Dashboard mobile view](docs/images/dashboard_mobile.png) | ![Dashboard desktop view](docs/images/dashboard_desktop.webp) |

| The board | Powered on | Connected to a laptop |
|---|---|---|
| ![Raspberry Pi Zero W board](docs/images/board_bare.webp) | ![Board powered on](docs/images/board_powered.webp) | ![Board connected via USB reader](docs/images/board_connected.webp) |


## How it's laid out

```
pentest-dropbox/
  setup/
    01_flash_prep/     -> files to drop onto the SD card's boot partition
    02_gadget_mode/     -> USB g_ether (Ethernet-over-USB) setup script
    03_tailscale/       -> Tailscale install + auto-connect script
    bootstrap.sh        -> master script, run once after first SSH login
  orchestrator/
    scanner.py          -> detects interfaces, runs nmap, saves loot
    app.py               -> Flask dashboard (Tailscale/WiFi-only, firewalled off usb0)
    requirements.txt
    templates/dashboard.html
    loot/                -> scan results land here (gitignored)
  systemd/
    dropbox-dashboard.service
    dropbox-scan.timer / .service
```

## Build phases

| Phase | What | Status |
|---|---|---|
| 0 | Flash Pi OS Lite, first-boot SSH | See `setup/01_flash_prep/` |
| 1 | USB Ethernet gadget mode (`g_ether`) | See `setup/02_gadget_mode/` |
| 2 | Tailscale auto-connect on boot | See `setup/03_tailscale/` |
| 3 | Python orchestrator + Flask dashboard | See `orchestrator/` |
| 4 | e-Paper HAT status display | Later, once hardware arrives |

## Quick start once your SD card is flashed

1. Flash **Raspberry Pi OS Lite (32-bit is fine for Zero W's single core)**
   with Raspberry Pi Imager, using its own OS-customisation (SSH + WiFi +
   hostname) — see `setup/01_flash_prep/README.md` for exact steps.
2. Before first boot, copy `setup/01_flash_prep/config_append.txt`'s
   contents into the boot partition's `config.txt`, and edit `cmdline.txt`
   as instructed there, to enable `g_ether` from boot.
3. Boot the Pi, SSH in, then run:
   ```
   curl -O <your-repo-raw-url>/setup/bootstrap.sh
   chmod +x bootstrap.sh
   sudo ./bootstrap.sh
   ```
   This installs Tailscale, Python deps, clones/copies the orchestrator,
   sets up the firewall rule blocking the dashboard from `usb0`, and
   enables the systemd services so everything survives reboots.
4. Open `http://<pi-tailscale-name>:5000` from your own device.

## Security note baked into the design

The Flask dashboard is deliberately **not** reachable from `usb0` (the
interface facing whatever you plug the Pi into). It's only exposed on
`wlan0`/`tailscale0`. See `setup/03_tailscale/firewall.sh`.
