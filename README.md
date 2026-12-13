# FMZK-AURA — Custom CLI ARGB Controller for Linux

A lightweight, 50 FPS Python CLI controller and background daemon for driving custom 5V Addressable RGB (ARGB) setups powered by an **Arduino Pro Micro (`ATmega32U4`)** over the **Adalight** serial protocol.

---

## Hardware & Protocol Architecture

- **Microcontroller:** Arduino Pro Micro (`ATmega32U4`)
  - Bootloader USB ID: `2341:0036`
  - Runtime Serial USB ID: `2341:8036` (mapped via udev to `/dev/fmzk-aura`)
- **Serial Protocol:** Adalight at `115200` baud (`0x41 0x64 0x61` magic header + 16-bit LED count + XOR checksum + raw RGB payload)
- **LED Topology (`36` LEDs total):**
  - **Pin 2 (Indices `0–23`):** 24-LED ARGB Strip
  - **Pin 3 (Indices `24–35`):** 12-LED ARGB Fan
- **Frame Rate:** `50 FPS` (`20 ms` frame interval) for smooth animations; `2 Hz` (`500 ms`) for CPU thermal polling

---

## Features

- **17 Lighting Modes:** Static colors, independent dual-zone strip/fan colors, static gradients, 12 smooth animated effects, and real-time CPU temperature mapping
- **18 Built-in Color Presets + Custom Hex:** Use named presets (`warmwhite`, `gold`, `cyan`, `purple`, etc.) or any `#RRGGBB` hex code
- **Collision-Free Process Control:** Launching a new `fmzk-aura` command automatically sends `SIGTERM` to any existing background instance via `/tmp/fmzk-aura.pid` and `/proc` scanning—preventing serial port conflicts
- **Wayland / Display Manager Safe:** Udev rules target `SUBSYSTEM=="tty"` exclusively with filtered triggers (`--subsystem-match=tty`), avoiding any interference with `systemd-logind` input seats
- **One-Command Automated Installer (`install.sh`):** Installs `pyserial`, configures `uucp`/`dialout` group permissions, masks `ModemManager`, creates `/dev/fmzk-aura`, installs the binary to `~/.local/bin/fmzk-aura`, and enables `fmzk-aura.service`

---

## Installation

### Option 1: One-Command Automated Setup (Recommended)

Run as your regular user (do **not** prefix with `sudo`; the script prompts for `sudo` only when configuring system packages and udev rules):

```bash
git clone https://github.com/Famouzak/FMZK-AURA.git ~/FMZK-AURA && ~/FMZK-AURA/install.sh
```

**Customizing Default Boot Animation:**
Pass CLI flags to `install.sh` (or re-run it anytime to update the systemd user service):

```bash
~/FMZK-AURA/install.sh -m aurora -b 0.75 -s 1.2
```

| Flag | Long Flag | Default | Description |
|------|-----------|---------|-------------|
| `-m` | `--mode` | `rainbow-sync` | Default lighting mode started on login |
| `-b` | `--brightness` | `0.8` | Default brightness scale (`0.0` to `1.0`) |
| `-s` | `--speed` | `2` | Default animation speed multiplier |

### Option 2: Manual Setup

1. **Install `pyserial`:**
   - Arch Linux: `sudo pacman -S --needed python python-pyserial`
   - Debian / Ubuntu: `sudo apt update && sudo apt install -y python3 python3-serial`
   - Fedora: `sudo dnf install -y python3 python3-pyserial`
   - openSUSE: `sudo zypper install -y python3 python3-pyserial`
2. **Add user to serial group & mask `ModemManager`:**
   ```bash
   sudo usermod -aG uucp "$USER"   # Use 'dialout' on Debian/Ubuntu/Fedora
   sudo systemctl disable --now ModemManager 2>/dev/null; sudo systemctl mask ModemManager
   ```
3. **Create udev rule & reload:**
   ```bash
   sudo tee /etc/udev/rules.d/99-fmzk-aura.rules >/dev/null << 'EOF'
   SUBSYSTEM=="tty", ATTRS{idVendor}=="2341", ATTRS{idProduct}=="0036", MODE="0666", GROUP="uucp"
   SUBSYSTEM=="tty", ATTRS{idVendor}=="2341", ATTRS{idProduct}=="8036", SYMLINK+="fmzk-aura", MODE="0666", GROUP="uucp"
   EOF
   sudo udevadm control --reload-rules
   sudo udevadm trigger --subsystem-match=tty --attr-match=idVendor=2341
   ```
4. **Install binary to `~/.local/bin`:**
   ```bash
   install -Dm755 fmzk-aura ~/.local/bin/fmzk-aura
   ```

---

## Usage

### Basic Commands

#### 1. Inspect Presets, Modes & CLI Help
```bash
# Display all 18 color presets and 17 lighting modes
fmzk-aura list

# Show CLI flags and syntax help
fmzk-aura --help
```

#### 2. Static Colors (`solid`, `dual`, `gradient`, `off`)
Static commands send 3 redundant frames to guarantee delivery and exit immediately (no background process left running):

```bash
# Single solid color using built-in presets
fmzk-aura solid white -b 0.7
fmzk-aura solid warmwhite -b 0.75
fmzk-aura solid amber -b 0.8

# Single solid color using custom hex codes (# optional)
fmzk-aura solid "#ff6a00" -b 0.8
fmzk-aura solid 00d4ff -b 0.7

# Dual-zone mode: <strip_color> <fan_color>
fmzk-aura dual cyan purple -b 0.8
fmzk-aura dual warmwhite deepblue -b 0.75
fmzk-aura dual "#ffaa00" "#1100ff" -b 0.8

# Smooth static gradient across all 36 LEDs: <start_color> <end_color>
fmzk-aura gradient gold magenta -b 0.8
fmzk-aura gradient cyan blue -b 0.75

# Turn off all LEDs
fmzk-aura off
```

#### 3. Animated & Reactive Modes (`-d` / `--daemon`)
By default, animated modes run in the foreground until stopped with `Ctrl+C`. Add `-d` (`--daemon`) to fork the animation cleanly into the background:

```bash
# Smooth rainbow effects
fmzk-aura rainbow -d -b 0.8 -s 1.0          # Flowing rainbow across all LEDs
fmzk-aura rainbow-sync -d -b 0.8 -s 2.0     # Synchronized color cycle across all LEDs

# Ambient & atmospheric effects
fmzk-aura sunset -d -b 0.8                  # Gold -> orange -> crimson sunset wave
fmzk-aura aurora -d -b 0.75 -s 1.2          # Mint, cyan, and purple northern lights
fmzk-aura cyber -d -b 0.8 -s 1.2            # Cyberpunk cyan <-> magenta wave
fmzk-aura ocean -d -b 0.8                   # Deep blue & cyan ocean swell
fmzk-aura fire -d -b 0.85 -s 1.0            # Flickering warm firelight

# Custom-color dynamic effects
fmzk-aura breath warmwhite -d -b 0.8 -s 1.0 # Smooth breathing pulse
fmzk-aura wave gold cyan -d -b 0.8 -s 1.2   # Two-color moving wave
fmzk-aura meteor cyan -d -b 0.9 -s 1.5      # Comet trail across the strip and fan
fmzk-aura scanner red -d -b 0.85 -s 1.2     # Knight Rider back-and-forth sweep
fmzk-aura sparkle white -d -b 0.8 -s 1.0    # Random starlight twinkle

# Real-time CPU temperature indicator (40°C = cyan/green -> 80°C+ = red)
fmzk-aura temp -d -b 0.8
```

#### 4. Advanced Options (Brightness, Speed & Custom Serial Port)
```bash
# Low-brightness night mode (25% brightness, slow speed)
fmzk-aura aurora -d -b 0.25 -s 0.6

# Override serial device path manually
fmzk-aura solid cyan -p /dev/ttyACM0
```

#### 5. Window Manager / Compositor Keybind Examples
You can bind quick lighting profiles directly in your Wayland compositor (e.g., Umbriel, Hyprland, Sway):

```toml
# Example (~/.config/umbriel/config.toml)
"Mod+F9"  = { action = "spawn fmzk-aura solid warmwhite -b 0.7", repeat = false }
"Mod+F10" = { action = "spawn fmzk-aura aurora -d -b 0.8", repeat = false }
"Mod+F11" = { action = "spawn systemctl --user start fmzk-aura.service", repeat = false }
"Mod+F12" = { action = "spawn fmzk-aura off", repeat = false }
```

---

## Command & Preset Reference

### CLI Options

```text
fmzk-aura <mode> [colors...] [-b BRIGHTNESS] [-s SPEED] [-d] [-p PORT]
```

| Option | Short | Default | Description |
|--------|-------|---------|-------------|
| `--brightness` | `-b` | `0.8` | Output brightness scale (`0.0` – `1.0`) |
| `--speed` | `-s` | `1.0` | Animation speed multiplier |
| `--daemon` | `-d` | `false` | Fork animated/reactive modes into the background |
| `--port` | `-p` | `/dev/fmzk-aura` | Serial device path (falls back to `/dev/ttyACM0`) |

### All Lighting Modes (`17`)

| Mode | Arguments | Type | Default Colors | Description |
|------|-----------|------|----------------|-------------|
| `solid` | `[color]` | Static | `white` | Uniform single color across all 36 LEDs |
| `dual` | `[strip] [fan]` | Static | `cyan purple` | Independent colors for Pin 2 strip (24 LEDs) and Pin 3 fan (12 LEDs) |
| `gradient` | `[c1] [c2]` | Static | `gold magenta` | Linear RGB gradient from LED 0 to LED 35 |
| `off` | — | Static | — | Sets all LEDs to `(0, 0, 0)` |
| `sunset` | — | Animated | — | Flowing warm sunset gradient (gold, orange, crimson) |
| `rainbow` | — | Animated | — | Continuous spatial HSV rainbow across all LEDs |
| `rainbow-sync` | — | Animated | — | Synchronized HSV hue rotation across all LEDs |
| `breath` | `[color]` | Animated | `white` | Gamma-curved breathing fade in/out |
| `wave` | `[c1] [c2]` | Animated | `gold cyan` | Sine-wave interpolation between two colors |
| `cyber` | — | Animated | — | Neon cyberpunk wave (`#00F5FF` <-> `#FF0082`) |
| `aurora` | — | Animated | — | Dual-wave northern lights (mint, cyan, purple) |
| `fire` | — | Animated | — | Stochastic warm ember flicker |
| `ocean` | — | Animated | — | Deep blue to cyan wave |
| `meteor` | `[color]` | Animated | `white` | Looping comet head with exponential decay tail |
| `scanner` | `[color]` | Animated | `red` | Bouncing Knight Rider scanner with fading trail |
| `sparkle` | `[color]` | Animated | `white` | Dim ambient base with random bright flashes |
| `temp` | — | Reactive | — | Reads `k10temp`/`coretemp`/`zenpower` (`40°C–80°C`) without polling GPU |

### Built-in Color Presets (`18`)

| Preset | RGB | Hex | Preset | RGB | Hex |
|--------|-----|-----|--------|-----|-----|
| `white` | `(255, 255, 255)` | `#FFFFFF` | `green` | `(0, 255, 0)` | `#00FF00` |
| `warmwhite` | `(255, 195, 120)` | `#FFC378` | `mint` | `(0, 255, 130)` | `#00FF82` |
| `warm` | `(255, 160, 70)` | `#FFA046` | `cyan` | `(0, 255, 220)` | `#00FFDC` |
| `gold` | `(255, 175, 0)` | `#FFAF00` | `blue` | `(0, 80, 255)` | `#0050FF` |
| `yellow` | `(255, 210, 0)` | `#FFD200` | `deepblue` | `(0, 20, 180)` | `#0014B4` |
| `sunset` | `(255, 95, 10)` | `#FF5F0A` | `purple` | `(170, 0, 255)` | `#AA00FF` |
| `amber` | `(255, 110, 0)` | `#FF6E00` | `magenta` | `(255, 0, 120)` | `#FF0078` |
| `red` | `(255, 0, 0)` | `#FF0000` | `pink` | `(255, 65, 160)` | `#FF41A0` |
| `crimson` | `(220, 0, 45)` | `#DC002D` | `off` | `(0, 0, 0)` | `#000000` |

---

## Managing the Systemd User Service

`install.sh` installs a user-level unit at `~/.config/systemd/user/fmzk-aura.service` so your lighting starts automatically upon desktop login without needing root privileges.

### How Service & Manual CLI Interaction Works
Whenever you run a manual command like `fmzk-aura solid white` or `fmzk-aura aurora -d`, `fmzk-aura` intentionally terminates the running `fmzk-aura.service` process (`SuccessExitStatus=SIGTERM`) so the two processes never fight over `/dev/fmzk-aura`. To return to your default boot animation, simply start the service again.

### Common Service Commands

```bash
# Check current service status and recent output
systemctl --user status fmzk-aura.service

# Resume / start your default boot animation after running manual CLI commands
systemctl --user start fmzk-aura.service

# Stop the background service (leaves LEDs at their last frame)
systemctl --user stop fmzk-aura.service

# Restart the service
systemctl --user restart fmzk-aura.service

# View real-time logs for debugging
journalctl --user -u fmzk-aura.service -f

# Enable or disable automatic startup on login
systemctl --user enable fmzk-aura.service
systemctl --user disable fmzk-aura.service
```

### Changing Default Boot Animation

**Method A — Re-run `install.sh` with new flags:**
```bash
~/FMZK-AURA/install.sh -m cyber -b 0.75 -s 1.2
```

**Method B — Edit the unit file directly:**
1. Open `~/.config/systemd/user/fmzk-aura.service` and edit the `ExecStart=` line (do **not** add `-d` inside `ExecStart`, as `Type=simple` manages the foreground process):
   ```ini
   [Unit]
   Description=Custom ARGB Controller (fmzk-aura)
   After=default.target

   [Service]
   Type=simple
   ExecStart=%h/.local/bin/fmzk-aura rainbow-sync -b 0.8 -s 2
   SuccessExitStatus=SIGTERM
   Restart=on-failure
   RestartSec=2

   [Install]
   WantedBy=default.target
   ```
2. Reload and restart:
   ```bash
   systemctl --user daemon-reload && systemctl --user restart fmzk-aura.service
   ```

### Complete Uninstallation

```bash
systemctl --user disable --now fmzk-aura.service
rm -f ~/.config/systemd/user/fmzk-aura.service ~/.local/bin/fmzk-aura
systemctl --user daemon-reload
sudo rm -f /etc/udev/rules.d/99-fmzk-aura.rules
sudo udevadm control --reload-rules
```

---

## Troubleshooting

### 1. `Failed to open /dev/fmzk-aura: [Errno 13] Permission denied`
- **Cause:** Your user was just added to the `uucp` (or `dialout`) group, which only takes effect on new login sessions, or the udev rule has not triggered yet.
- **Solution:**
  1. Log out and log back in (or reboot) so group membership applies to your session (`groups` should list `uucp` or `dialout`).
  2. Re-trigger the tty udev rule or unplug/replug the Arduino USB cable:
     ```bash
     sudo udevadm control --reload-rules
     sudo udevadm trigger --subsystem-match=tty --attr-match=idVendor=2341
     ```

### 2. `/dev/fmzk-aura: No such file or directory`
- **Cause:** The Arduino Pro Micro is not detected in runtime mode (`2341:8036`), is stuck in bootloader mode (`2341:0036`), or is connected with a charge-only USB cable.
- **Solution:**
  1. Check USB detection:
     ```bash
     lsusb | grep 2341
     ```
     Expected output: `ID 2341:8036 Arduino SA Arduino Micro` (or `Pro Micro`).
  2. Check kernel serial logs:
     ```bash
     dmesg | grep -iE "ttyACM|2341|cdc_acm" | tail -n 10
     ```
  3. If nothing appears, test a known data-capable Micro-USB / USB-C cable or a direct motherboard USB 2.0 port.

### 3. `Device or resource busy` or Flickering Right After Plugging In
- **Cause:** `ModemManager` probes newly attached `cdc_acm` (`/dev/ttyACM*`) devices on Linux by sending AT modem commands, interrupting the Adalight stream.
- **Solution:** Ensure `ModemManager` is stopped and masked:
  ```bash
  sudo systemctl disable --now ModemManager
  sudo systemctl mask ModemManager
  ```

### 4. `fmzk-aura: command not found`
- **Cause:** `~/.local/bin` was added to `~/.bashrc` and `~/.profile`, but your current terminal session was opened before installation.
- **Solution:** Open a new terminal window or reload your shell profile:
  ```bash
  source ~/.bashrc
  ```

### 5. `temp` Mode Stays Static Cyan/Green Under CPU Load
- **Cause:** `get_cpu_temp()` reads `temp1_input` from the first `hwmon` sensor named `k10temp` (AMD), `coretemp` (Intel), or `zenpower`. Some motherboards expose package temperature under a different `temp*_input` index or driver name.
- **Solution:** Inspect your available hwmon sensors:
  ```bash
  grep -H "" /sys/class/hwmon/hwmon*/name /sys/class/hwmon/hwmon*/temp*_input 2>/dev/null
  ```
  If your CPU package sensor uses a different file (e.g., `temp2_input`), update `temp1_input` in `get_cpu_temp()` inside `~/.local/bin/fmzk-aura`.

### 6. Wrong Colors (e.g., Red Shows as Green) or LEDs Cut Off Early
- **Cause:** Mismatch between the Python script constants and your flashed Arduino FastLED firmware.
- **Solution:** Verify your Arduino sketch matches:
  - Color order: `GRB` (`FastLED.addLeds<WS2812B, PIN, GRB>(...)`)
  - Baud rate: `115200`
  - Total LED count: `36` (`STRIP_COUNT = 24` on Pin 2 + `FAN_COUNT = 12` on Pin 3). If you add or remove LEDs, update `STRIP_COUNT` and `FAN_COUNT` at the top of `fmzk-aura` and re-run `./install.sh`.

### 7. Service Shows `inactive (dead)` After Running a Manual Command
- **Cause:** Normal behavior—running `fmzk-aura solid ...` or `fmzk-aura off` intentionally stops `fmzk-aura.service` so your manual selection is not overwritten.
- **Solution:** Run `systemctl --user start fmzk-aura.service` whenever you want to resume the systemd background animation.
