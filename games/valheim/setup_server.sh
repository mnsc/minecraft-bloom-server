#!/usr/bin/env bash
set -euo pipefail

### === Config ===
INSTALL_DIR="/home/valheim/ValheimDedicatedServer"
USER="valheim"
GROUP="valheim"
STEAM_APP_ID="896660"

SAVES_DIR="${INSTALL_DIR}/saves/worlds_local"
STEAMCMD_DIR="/home/${USER}/.steamcmd"

echo "==> Creating user (if needed)..."
if ! id -u "$USER" >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash "$USER"
fi

echo "==> Installing packages..."
dpkg --add-architecture i386
apt-get update -y
apt-get install -y curl lib32gcc-s1 tar libsdl2-2.0-0

echo "==> Installing SteamCMD from Valve..."
mkdir -p "$STEAMCMD_DIR"
curl -fsSL "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz" \
  | tar -xz -C "$STEAMCMD_DIR"
chown -R "${USER}:${GROUP}" "$STEAMCMD_DIR"

STEAMCMD="${STEAMCMD_DIR}/steamcmd.sh"

echo "==> Initializing SteamCMD (first-run self-update)..."
sudo -u "$USER" "$STEAMCMD" +quit || true

echo "==> Downloading Valheim Dedicated Server (app ${STEAM_APP_ID})..."
sudo -u "$USER" "$STEAMCMD" \
  +login anonymous \
  +force_install_dir "$INSTALL_DIR" \
  +app_update "$STEAM_APP_ID" validate \
  +quit

echo "==> Creating save directory..."
mkdir -p "$SAVES_DIR"
chown -R "$USER:$GROUP" "$INSTALL_DIR"

echo "==> Opening firewall ports (if ufw is active)..."
if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
  ufw allow 2456:2458/udp
  ufw allow 2456:2458/tcp
fi

echo "==> Creating placeholder server.conf (pushed by bgc_sync_up.sh)..."
cat > "${INSTALL_DIR}/server.conf" <<'EOF'
# Managed by bloom-game-control — overwritten on bgc_sync_up.sh
SERVER_NAME=Valheim Server
WORLD_NAME=MyWorld
SERVER_PASSWORD=changeme
SERVER_PORT=2456
SERVER_PUBLIC=0
EOF
chown "$USER:$GROUP" "${INSTALL_DIR}/server.conf"

echo "==> Creating systemd service..."
cat > /etc/systemd/system/valheim.service <<EOF
[Unit]
Description=Valheim Dedicated Server
After=network.target

[Service]
Type=simple
User=$USER
Group=$GROUP
WorkingDirectory=$INSTALL_DIR
EnvironmentFile=${INSTALL_DIR}/server.conf

ExecStart=${INSTALL_DIR}/valheim_server.x86_64 \\
  -name "\${SERVER_NAME}" \\
  -port "\${SERVER_PORT}" \\
  -world "\${WORLD_NAME}" \\
  -password "\${SERVER_PASSWORD}" \\
  -public "\${SERVER_PUBLIC}" \\
  -savedir "${INSTALL_DIR}/saves" \\
  -nographics \\
  -batchmode

Restart=on-failure
RestartSec=10

NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable valheim.service

echo
echo "============================================================"
echo "✅ Valheim Dedicated Server installed."
echo
echo "Install dir: $INSTALL_DIR"
echo "Saves:       $SAVES_DIR"
echo "Config:      ${INSTALL_DIR}/server.conf  (managed by bgc)"
echo
echo "Ports (TCP+UDP): 2456, 2457, 2458"
echo "Service:     valheim.service (enabled; started by bgc_sync_up.sh)"
echo "============================================================"
