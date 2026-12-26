# Phase 1 — USB Ethernet gadget mode (g_ether)

Goal: when you plug the Pi into a target laptop's USB port using the
**data** port (the one next to the mini-HDMI, not the power-only one at
the edge), the laptop sees a new USB Ethernet adapter, and so does the Pi
(as `usb0`) — a private link between the two, independent of whatever
network the laptop is actually on.

## What the script does

1. Enables the `dwc2` USB controller overlay (puts the Pi's USB port into
   peripheral/device mode instead of host mode).
2. Loads the `g_ether` kernel module at boot, which presents the Pi as a
   USB Ethernet device to whatever it's plugged into.
3. Gives the Pi's `usb0` interface a fixed address (`192.168.7.1`).
4. Installs `dnsmasq`, scoped to `usb0` only, so the target laptop
   automatically gets an IP (`192.168.7.2`–`.10`) the moment it's
   plugged in — no manual network config needed on the target side.

## Run it

SSH into the Pi (from Phase 0), then:

```
chmod +x setup_g_ether.sh
sudo ./setup_g_ether.sh
sudo reboot
```

## After reboot — verify it worked

1. Plug the Pi into your own laptop via the **data** USB port.
2. On the laptop, check for a new network adapter ("USB Ethernet",
   "RNDIS", or similar depending on OS) — it should get an IP in the
   `192.168.7.2`–`.10` range automatically.
3. From the laptop, ping the Pi:
   ```
   ping 192.168.7.1
   ```
4. SSH into the Pi over this link too, as a sanity check:
   ```
   ssh <your-username>@192.168.7.1
   ```

If that works, `usb0` is live and the orchestrator (Phase 3) will be able
to scan it like any other interface.

Next: `setup/03_tailscale/README.md`.
