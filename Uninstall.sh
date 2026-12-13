#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -eq 0 ]]; then
  echo "[ERROR] Do not run uninstall.sh with sudo. Run as your normal user (it will prompt for sudo when needed)."
  exit 1
fi

BIN_PATH="$HOME/.local/bin/fmzk-aura"
SERVICE_PATH="$HOME/.config/systemd/user/fmzk-aura.service"
UDEV_RULE="/etc/udev/rules.d/99-fmzk-aura.rules"
PID_FILE="/tmp/fmzk-aura.pid"

echo "==> [1/4] Turning off LEDs and stopping fmzk-aura.service..."
if [[ -x "$BIN_PATH" ]]; then
  "$BIN_PATH" off 2>/dev/null || true
fi
systemctl --user disable --now fmzk-aura.service 2>/dev/null || true
pkill -f "fmzk-aura" 2>/dev/null || true
rm -f "$PID_FILE"

echo "==> [2/4] Removing systemd user service and binary..."
rm -f "$SERVICE_PATH" "$BIN_PATH"
systemctl --user daemon-reload

echo "==> [3/4] Removing udev rule..."
if [[ -f "$UDEV_RULE" ]]; then
  sudo rm -f "$UDEV_RULE"
  sudo udevadm control --reload-rules
  sudo udevadm trigger --subsystem-match=tty --attr-match=idVendor=2341
fi

echo "==> [4/4] Cleanup complete!"
echo "Note: python-pyserial, user group membership, and the cloned repo directory were kept intact."
echo "To remove the cloned repository folder as well, run: rm -rf ~/FMZK-AURA"
