# Phase 2 — Tailscale (out-of-band remote access) + firewall

Goal: the Pi connects home over WiFi to your private Tailscale mesh VPN on
every boot, so you can reach it from anywhere — behind NAT, behind a
firewall, doesn't matter. And: the Flask dashboard (built in Phase 3) is
locked so it's only reachable over WiFi/Tailscale, never over the `usb0`
link to whatever you've plugged the Pi into.

## 1. Get a Tailscale auth key

1. Create a free account at https://tailscale.com (if you don't have one).
2. Go to https://login.tailscale.com/admin/settings/keys
3. Generate a **reusable, pre-authorized** key (so you can re-flash the SD
   card later without re-doing this step by hand). Keep it secret — treat
   it like a password.

## 2. Install Tailscale on the Pi

SSH into the Pi, then:

```
chmod +x install_tailscale.sh
sudo ./install_tailscale.sh <your-auth-key>
```

This installs Tailscale, enables it to start on boot, and connects it to
your tailnet under the hostname `dropbox`.

Check it worked:
```
tailscale status
tailscale ip -4
```
Note that IP (or just use `dropbox` as the hostname via Tailscale's
built-in MagicDNS) — this is how you'll reach the dashboard from your
phone or laptop later, from anywhere.

## 3. Lock down the firewall

This is the step that keeps the dashboard hidden from whatever the Pi is
plugged into over USB.

```
chmod +x firewall.sh
sudo ./firewall.sh
```

What it does:
- Default: deny all incoming
- Allow SSH (port 22) on `wlan0`, `tailscale0`, and `usb0` (handy for
  debugging over any link)
- Allow the dashboard (port 5000) on `wlan0` and `tailscale0` **only**
- `usb0` gets no route to port 5000 at all — a machine plugged into the
  Pi over USB cannot see the dashboard, no matter what

Verify:
```
sudo ufw status verbose
```

Next: `orchestrator/` for the actual scanning + dashboard code.
