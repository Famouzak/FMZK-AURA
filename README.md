# FMZK-RGB-ARDUINO

# ergebeh 🌈

Custom CLI & background daemon controller untuk DIY Arduino ARGB Hub (Adalight protocol, 50 FPS, 16 mode pencahayaan).

## Spesifikasi Default
- **Baudrate:** `115200`
- **LED Layout:** 24 LED Strip + 12 LED Fan (Total 36 LED)
- **Hardware ID:** VID `2341` / PID `8036` (symlink otomatis ke `/dev/ergebeh`)

## Instalasi

```bash
git clone [https://github.com/USERNAME/ergebeh.git](https://github.com/USERNAME/ergebeh.git)
cd ergebeh
chmod +x install.sh uninstall.sh
./install.sh

## MANAGEMENT SERVICES
systemctl --user status ergebeh.service
systemctl --user restart ergebeh.service
systemctl --user stop ergebeh.service
