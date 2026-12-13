#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -eq 0 ]]; then
  echo "[ERROR] Do not run install.sh with sudo. Run as your normal user (it will prompt for sudo when needed)."
  exit 1
fi

# Default user systemd service configuration (can be overridden via CLI arguments)
MODE="rainbow-sync"
BRIGHTNESS="0.8"
SPEED="2"

while [[ $# -gt 0 ]]; do
  case "$1" in
    -m|--mode)       MODE="$2"; shift 2 ;;
    -b|--brightness) BRIGHTNESS="$2"; shift 2 ;;
    -s|--speed)      SPEED="$2"; shift 2 ;;
    -h|--help)
      echo "Usage  : ./install.sh [-m mode] [-b brightness] [-s speed]"
      echo "Example: ./install.sh -m rainbow-sync -b 0.8 -s 2"
      exit 0
      ;;
    *)
      echo "Unknown argument: $1"
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
SOURCE_SCRIPT="$SCRIPT_DIR/fmzk-aura"
BIN_DIR="$HOME/.local/bin"
SERVICE_DIR="$HOME/.config/systemd/user"

if [[ ! -f "$SOURCE_SCRIPT" ]]; then
  echo "[ERROR] fmzk-aura script not found in $SCRIPT_DIR"
  exit 1
fi

echo "==> [1/6] Installing python-pyserial dependency..."
if command -v pacman &>/dev/null; then
  sudo pacman -S --needed --noconfirm python python-pyserial
elif command -v apt-get &>/dev/null; then
  sudo apt-get update
  sudo apt-get install -y python3 python3-serial
elif command -v dnf &>/dev/null; then
  sudo dnf install -y python3 python3-pyserial
elif command -v zypper &>/dev/null; then
  sudo zypper install -y python3 python3-pyserial
else
  echo "[WARNING] Unrecognized package manager. Ensure python3 and pyserial are installed."
fi

echo "==> [2/6] Configuring serial permissions and masking ModemManager..."
if getent group uucp &>/dev/null; then
  sudo usermod -aG uucp "$USER"
  SERIAL_GROUP="uucp"
elif getent group dialout &>/dev/null; then
  sudo usermod -aG dialout "$USER"
  SERIAL_GROUP="dialout"
else
  SERIAL_GROUP="uucp"
fi

if systemctl list-unit-files ModemManager.service &>/dev/null; then
  sudo systemctl disable --now ModemManager 2>/dev/null || true
  sudo systemctl mask ModemManager 2>/dev/null || true
fi

echo "==> [3/6] Setting up udev rule for Arduino Pro Micro (/dev/fmzk-aura)..."
# Clean up legacy ergebeh udev rule if migrating
sudo rm -f /etc/udev/rules.d/99-ergebeh.rules

sudo tee /etc/udev/rules.d/99-fmzk-aura.rules >/dev/null << UDEV
# Custom ARGB Controller - Arduino Pro Micro (ATmega32U4)
SUBSYSTEM=="tty", ATTRS{idVendor}=="2341", ATTRS{idProduct}=="0036", MODE="0666", GROUP="$SERIAL_GROUP"
SUBSYSTEM=="tty", ATTRS{idVendor}=="2341", ATTRS{idProduct}=="8036", SYMLINK+="fmzk-aura", MODE="0666", GROUP="$SERIAL_GROUP"
UDEV

sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=tty --attr-match=idVendor=2341

echo "==> [4/6] Installing fmzk-aura binary to $BIN_DIR..."
mkdir -p "$BIN_DIR"
install -Dm755 "$SOURCE_SCRIPT" "$BIN_DIR/fmzk-aura"

grep -q '\.local/bin' "$HOME/.profile" 2>/dev/null || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.profile"
grep -q '\.local/bin' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"

echo "==> [5/6] Creating user systemd service (fmzk-aura.service)..."
# Disable legacy ergebeh.service if present
systemctl --user disable --now ergebeh.service 2>/dev/null || true
rm -f "$SERVICE_DIR/ergebeh.service" "$HOME/.local/bin/ergebeh"

mkdir -p "$SERVICE_DIR"
cat << SERVICE > "$SERVICE_DIR/fmzk-aura.service"
[Unit]
Description=Custom ARGB Controller (fmzk-aura)
After=default.target

[Service]
Type=simple
ExecStart=%h/.local/bin/fmzk-aura $MODE -b $BRIGHTNESS -s$SPEED
SuccessExitStatus=SIGTERM
Restart=on-failure
RestartSec=2

[Install]
WantedBy=default.target
SERVICE

echo "==> [6/6] Enabling and starting fmzk-aura.service..."
systemctl --user daemon-reload
systemctl --user enable --now fmzk-aura.service
systemctl --user restart fmzk-aura.service

echo ""
echo "Done! Current service status:"
systemctl --user status fmzk-aura.service --no-pager -n 5
