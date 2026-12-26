# Phase 0 — Flash Pi OS Lite + headless SSH

Goal: end up with a Pi Zero W that boots, joins your home WiFi, and lets
you SSH in — with zero monitor/keyboard ever touched.

## 1. Install Raspberry Pi Imager

Download from https://www.raspberrypi.com/software/ (Windows version).

## 2. Choose the OS

- Device: **Raspberry Pi Zero W**
- OS: **Raspberry Pi OS Lite (32-bit)**

  Use the 32-bit Lite image, not 64-bit. The original Zero W has a
  single-core ARM11 CPU with no 64-bit instructions worth using here —
  32-bit is the officially supported, lighter, more compatible choice for
  this exact board.

- Storage: your SanDisk 32GB microSD card

## 3. Open OS customisation BEFORE writing (critical step)

After picking the OS and storage, click the gear icon (or press
`Ctrl+Shift+X`) — this is what makes the Pi headless-ready on first boot.

Set:

- **Hostname**: `dropbox` (or whatever you like — you'll use
  `dropbox.local` to find it on your network)
- **Enable SSH**: yes, "Use password authentication" (simplest to start;
  you can switch to key-only later)
- **Username/password**: pick something real, not `pi`/`raspberry` —
  this device will eventually sit on networks you don't fully trust
- **Configure wireless LAN**: your home WiFi SSID + password, and set the
  wireless LAN country (needed or WiFi radio stays off)
- **Set locale settings**: your timezone + keyboard layout

Click **Save**, then **Write**. Confirm you're writing to the SD card
(not your laptop's drive!) when prompted.

## 4. First boot

1. Eject the SD card safely, put it in the Pi Zero W.
2. Plug the Pi's **power-only** micro-USB port (the one at the edge, not
   the data port in the middle) into a USB power source.
3. Wait ~60–90 seconds for first boot (it resizes the filesystem on first
   run, so it's slower than later boots).
4. From your laptop, on the same WiFi:
   ```
   ping dropbox.local
   ```
   If that resolves, SSH in:
   ```
   ssh <your-username>@dropbox.local
   ```
   If `.local` resolution doesn't work on your network, check your
   router's admin page for the device named `dropbox` and SSH to its IP
   instead.

Once you're in, you're done with Phase 0 — move on to
`setup/02_gadget_mode/README.md`.
