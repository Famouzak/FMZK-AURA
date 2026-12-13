#!/usr/bin/env bash
set -euo pipefail

echo "🗑️ Menghapus ergebeh..."

systemctl --user disable --now ergebeh.service 2>/dev/null || true
rm -f "$HOME/.config/systemd/user/ergebeh.service"
systemctl --user daemon-reload

rm -f "$HOME/.local/bin/ergebeh"
rm -f /tmp/ergebeh.pid

sudo rm -f /etc/udev/rules.d/99-ergebeh.rules
sudo udevadm control --reload-rules

echo "✅ ergebeh berhasil dihapus."
