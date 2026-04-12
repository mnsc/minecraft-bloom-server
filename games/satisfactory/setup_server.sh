#!/usr/bin/env bash
set -euo pipefail

### === Config ===
INSTALL_DIR="/home/satisfactory/SatisfactoryDedicatedServer"
USER="satisfactory"
GROUP="satisfactory"
STEAM_APP_ID="1690800"

echo "==> Creating user (if needed)..."
if ! id -u "$USER" >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash "$USER"
fi

STEAMCMD_DIR="/home/${USER}/.steamcmd"

echo "==> Installing packages..."
dpkg --add-architecture i386
apt-get update -y
apt-get install -y curl lib32gcc-s1 tar

echo "==> Installing SteamCMD from Valve (no package manager required)..."
mkdir -p "$STEAMCMD_DIR"
curl -fsSL "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz" \
  | tar -xz -C "$STEAMCMD_DIR"
chown -R "${USER}:${GROUP}" "$STEAMCMD_DIR"

STEAMCMD="${STEAMCMD_DIR}/steamcmd.sh"

echo "==> Initializing SteamCMD (first run self-update)..."
sudo -u "$USER" "$STEAMCMD" +quit || true

echo "==> Downloading Satisfactory Dedicated Server via SteamCMD..."
sudo -u "$USER" "$STEAMCMD" \
  +login anonymous \
  +force_install_dir "$INSTALL_DIR" \
  +app_update "$STEAM_APP_ID" validate \
  +quit

echo "==> Creating save and config directories..."
SAVES_DIR="${INSTALL_DIR}/FactoryGame/Saved/SaveGames"
CONFIG_DIR="${INSTALL_DIR}/FactoryGame/Saved/Config/LinuxServer"
mkdir -p "$SAVES_DIR" "$CONFIG_DIR"
chown -R "$USER:$GROUP" "${INSTALL_DIR}/FactoryGame"

echo "==> Opening firewall ports (if ufw is active)..."
if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
  ufw allow 7777/udp
  ufw allow 15000/udp
  ufw allow 15777/udp
fi

echo "==> Creating systemd service..."
cat > /etc/systemd/system/satisfactory.service <<EOF
[Unit]
Description=Satisfactory Dedicated Server
After=network.target

[Service]
Type=simple
User=$USER
Group=$GROUP
WorkingDirectory=$INSTALL_DIR

ExecStart=${INSTALL_DIR}/FactoryServer.sh
Restart=on-failure
RestartSec=10

NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable satisfactory.service

echo
echo "============================================================"
echo "✅ Satisfactory Dedicated Server installed."
echo
echo "Install dir: $INSTALL_DIR"
echo "Saves:       ${SAVES_DIR}"
echo "Config:      ${CONFIG_DIR}"
echo
echo "Ports (UDP): 7777, 15000, 15777"
echo "Service:     satisfactory.service (enabled; started by bgc_sync_up.sh)"
echo "============================================================"
