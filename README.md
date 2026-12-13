cat << 'EOF' > README.md
# FMZK-AURA — Custom CLI ARGB Controller for Linux

A lightweight, 50 FPS Python CLI controller and background daemon for driving custom 5V Addressable RGB (ARGB) setups powered by an **Arduino Pro Micro (`ATmega32U4`)** over the **Adalight** serial protocol.

---

## Hardware Architecture

- **Microcontroller:** Arduino Pro Micro (`ATmega32U4` — USB VID `2341`, PID `0036` / `8036`)
- **Firmware Protocol:** Adalight serial at `115200` baud
- **LED Layout (`36` LEDs total):**
  - **Pin 2:** 24-LED ARGB Strip (`0–23`)
  - **Pin 3:** 12-LED ARGB Fan (`24–35`)

---

## Features

- **17 Lighting Modes:** Static colors, dual-zone strip/fan colors, gradients, smooth 50 FPS animations (`sunset`, `rainbow`, `rainbow-sync`, `breath`, `wave`, `cyber`, `aurora`, `fire`, `ocean`, `meteor`, `scanner`, `sparkle`), and real-time CPU temperature indicator (`temp`)
- **18 Built-in Color Presets + Custom Hex:** Use named presets (`warmwhite`, `gold`, `cyan`, `purple`, etc.) or any `#RRGGBB` hex color
- **Collision-Free Process Management:** Running any new `fmzk-aura` command automatically terminates the previous background animation cleanly via PID/process tracking
- **One-Command Automated Installer (`install.sh`):** Installs `pyserial`, configures `uucp`/`dialout` group access, masks `ModemManager` to prevent serial port locking, creates a `/dev/fmzk-aura` udev symlink, installs the CLI to `~/.local/bin/fmzk-aura`, and enables `fmzk-aura.service`

---

## Installation

### One-Command Automated Setup

Clone the repository and execute `install.sh` as your regular user:

```bash
git clone [https://github.com/Famouzak/FMZK-AURA.git](https://github.com/Famouzak/FMZK-AURA.git) ~/FMZK-AURA && ~/FMZK-AURA/install.sh

## Usage
## Basic Commands

# List all 18 color presets and 17 lighting modes
fmzk-aura list

# Static colors
fmzk-aura solid white -b 0.7
fmzk-aura solid warmwhite -b 0.75
fmzk-aura solid "#ff6a00" -b 0.8

# Dual-zone (Strip = cyan, Fan = purple)
fmzk-aura dual cyan purple -b 0.8

# Static gradient across all 36 LEDs
fmzk-aura gradient gold magenta -b 0.8

# Background animations (-d runs as daemon)
fmzk-aura sunset -d -b 0.8
fmzk-aura aurora -d -b 0.75
fmzk-aura cyber -d -b 0.8 -s 1.2
fmzk-aura fire -d -b 0.8

# Real-time CPU temperature indicator (reads k10temp / coretemp / zenpower)
fmzk-aura temp -d -b 0.8

# Turn off all LEDs
fmzk-aura off
