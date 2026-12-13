#!/usr/bin/env bash
set -euo pipefail

# Pastikan script tidak dijalankan langsung sebagai root (agar $HOME & systemd --user akurat)
if [[ $EUID -eq 0 ]]; then
    echo "❌ Jangan jalankan script ini dengan sudo! Jalankan sebagai user biasa: ./install.sh"
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -f "$SCRIPT_DIR/ergebeh" ]]; then
    echo "❌ File 'ergebeh' tidak ditemukan di $SCRIPT_DIR"
    exit 1
fi

echo "🚀 Memulai instalasi Custom ARGB Controller (ergebeh)..."

# 1. Install python-pyserial sesuai package manager
echo "📦 Menginstall dependency pyserial..."
if command -v pacman &>/dev/null; then
    sudo pacman -S --needed --noconfirm python-pyserial
    SERIAL_GROUP="uucp"
elif command -v apt-get &>/dev/null; then
    sudo apt-get update && sudo apt-get install -y python3-serial
    SERIAL_GROUP="dialout"
elif command -v dnf &>/dev/null; then
    sudo dnf install -y python3-pyserial
    SERIAL_GROUP="dialout"
else
    echo "⚠️ Package manager tidak dikenali, mencoba install via pip..."
    pip install --user pyserial
    SERIAL_GROUP="uucp"
fi

# 2. Tambahkan user ke grup serial
echo "👤 Menambahkan $USER ke grup $SERIAL_GROUP..."
sudo usermod -aG "$SERIAL_GROUP" "$USER"

# 3. Matikan ModemManager agar tidak membajak port Arduino/MCU saat boot
if systemctl list-unit-files | grep -q ModemManager.service; then
    echo "🛑 Menonaktifkan ModemManager..."
    sudo systemctl disable --now ModemManager 2>/dev/null || true
    sudo systemctl mask ModemManager 2>/dev/null || true
fi

# 4. Pasang udev rules
echo "🔌 Memasang udev rules (/etc/udev/rules.d/99-ergebeh.rules)..."
sudo tee /etc/udev/rules.d/99-ergebeh.rules >/dev/null << EOF
SUBSYSTEM=="tty", ATTRS{idVendor}=="2341", ATTRS{idProduct}=="0036", MODE="0666", GROUP="$SERIAL_GROUP"
SUBSYSTEM=="tty", ATTRS{idVendor}=="2341", ATTRS{idProduct}=="8036", SYMLINK+="ergebeh", MODE="0666", GROUP="$SERIAL_GROUP"
EOF

sudo udevadm control --reload-rules
sudo udevadm trigger

# 5. Copy binary script ke ~/.local/bin
echo "📂 Menyalin binary ke ~/.local/bin/ergebeh..."
mkdir -p "$HOME/.local/bin"
cp "$SCRIPT_DIR/ergebeh" "$HOME/.local/bin/ergebeh"
chmod +x "$HOME/.local/bin/ergebeh"

# 6. Pastikan ~/.local/bin ada di PATH
for rc in "$HOME/.profile" "$HOME/.bashrc" "$HOME/.zshrc"; do
    if [[ -f "$rc" ]]; then
        grep -q '\.local/bin' "$rc" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$rc"
    fi
done
export PATH="$HOME/.local/bin:$PATH"

# 7. Buat systemd user service
echo "⚙️ Mengkonfigurasi systemd user service..."
mkdir -p "$HOME/.config/systemd/user"
cat << 'EOF' > "$HOME/.config/systemd/user/ergebeh.service"
[Unit]
Description=Custom ARGB Controller (ergebeh)
After=default.target

[Service]
Type=simple
ExecStart=%h/.local/bin/ergebeh rainbow-sync -b 0.8 -s 2
SuccessExitStatus=SIGTERM
Restart=on-failure
RestartSec=2

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now ergebeh.service

echo ""
echo "✅ Instalasi selesai!"
echo "💡 Catatan: Jika baru pertama kali ditambahkan ke grup '$SERIAL_GROUP', silakan logout/login (atau reboot) jika port /dev/ergebeh belum bisa diakses."
echo "🎨 Coba jalankan: ergebeh list"
