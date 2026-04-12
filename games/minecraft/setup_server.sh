#!/usr/bin/env bash
set -euo pipefail

### === Config ===
INSTALL_DIR="/opt/minecraft/server"
WORLD_DIR="/srv/minecraft/worlds"
USER="minecraft"
GROUP="minecraft"

# Optional: pin version with env var, e.g. MC_VERSION=1.21.1
MC_VERSION="${MC_VERSION:-}"

JAVA_XMS="${JAVA_XMS:-2G}"
JAVA_XMX="${JAVA_XMX:-2G}"

PAPER_PROJECT="paper"
PAPER_API_BASE="https://fill.papermc.io/v3"

# PaperMC asks for a non-generic User-Agent; set yours if you want.
USER_AGENT="${USER_AGENT:-mc-ephemeral-server/1.0 (mailto:you@example.com)}"

echo "==> Installing packages..."
apt-get update -y
apt-get install -y curl jq openjdk-21-jre-headless ca-certificates

echo "==> Creating user (if needed)..."
if ! id -u "$USER" >/dev/null 2>&1; then
  useradd --system --home-dir "$INSTALL_DIR" --create-home --shell /usr/sbin/nologin "$USER"
fi

echo "==> Creating directories..."
mkdir -p "$INSTALL_DIR" "$WORLD_DIR"
chown -R "$USER:$GROUP" "$INSTALL_DIR" "$WORLD_DIR"

get_all_versions() {
  curl -fsSL -H "User-Agent: $USER_AGENT" \
    "$PAPER_API_BASE/projects/$PAPER_PROJECT" | \
    jq -r '.versions | to_entries[] | .value[]' | \
    sort -V -r
}

pick_build_url_for_version() {
  local ver="$1"
  local builds_json url
  builds_json="$(curl -fsSL -H "User-Agent: $USER_AGENT" \
    "$PAPER_API_BASE/projects/$PAPER_PROJECT/versions/$ver/builds")"

  # builds endpoint returns an array on success
  if ! echo "$builds_json" | jq -e 'type=="array"' >/dev/null 2>&1; then
    return 1
  fi

  # Prefer RECOMMENDED, fallback to STABLE
  url="$(echo "$builds_json" | jq -r '
    (first(.[] | select(.channel=="RECOMMENDED") | .downloads."server:default".url) // empty)
    // (first(.[] | select(.channel=="STABLE") | .downloads."server:default".url) // empty)
  ')"

  [[ -n "$url" && "$url" != "null" ]] && { echo "$url"; return 0; }
  return 1
}

echo "==> Selecting Paper download URL..."
FOUND_VERSION=""
PAPER_URL=""

if [[ -n "$MC_VERSION" ]]; then
  echo "==> Using requested MC_VERSION=$MC_VERSION"
  PAPER_URL="$(pick_build_url_for_version "$MC_VERSION" || true)"
  [[ -n "$PAPER_URL" ]] || { echo "ERROR: No RECOMMENDED/STABLE Paper build found for MC_VERSION=$MC_VERSION"; exit 1; }
  FOUND_VERSION="$MC_VERSION"
else
  echo "==> No MC_VERSION set; picking newest version with a RECOMMENDED/STABLE build..."
  while read -r ver; do
    PAPER_URL="$(pick_build_url_for_version "$ver" || true)"
    if [[ -n "$PAPER_URL" ]]; then
      FOUND_VERSION="$ver"
      break
    fi
  done < <(get_all_versions)

  [[ -n "$PAPER_URL" ]] || { echo "ERROR: Could not find any RECOMMENDED/STABLE Paper build for any version."; exit 1; }
fi

echo "==> Found Paper build for Minecraft $FOUND_VERSION"
echo "==> Download URL: $PAPER_URL"

echo "==> Downloading Paper to $INSTALL_DIR/paper.jar ..."
curl -fsSL -H "User-Agent: $USER_AGENT" -o "$INSTALL_DIR/paper.jar" "$PAPER_URL"
chown "$USER:$GROUP" "$INSTALL_DIR/paper.jar"

echo "==> Accepting EULA..."
cat > "$INSTALL_DIR/eula.txt" <<EOF
eula=true
EOF
chown "$USER:$GROUP" "$INSTALL_DIR/eula.txt"

echo "==> Setting up separate world directory via symlinks..."
mkdir -p "$WORLD_DIR/world" "$WORLD_DIR/world_nether" "$WORLD_DIR/world_the_end"
chown -R "$USER:$GROUP" "$WORLD_DIR"

ln -sfn "$WORLD_DIR/world"         "$INSTALL_DIR/world"
ln -sfn "$WORLD_DIR/world_nether"  "$INSTALL_DIR/world_nether"
ln -sfn "$WORLD_DIR/world_the_end" "$INSTALL_DIR/world_the_end"
chown -h "$USER:$GROUP" "$INSTALL_DIR/world" "$INSTALL_DIR/world_nether" "$INSTALL_DIR/world_the_end"

echo "==> Creating systemd service..."
cat > /etc/systemd/system/minecraft.service <<EOF
[Unit]
Description=Paper Minecraft Server
After=network.target

[Service]
Type=simple
User=$USER
Group=$GROUP
WorkingDirectory=$INSTALL_DIR
LimitNOFILE=100000

ExecStart=/usr/bin/java \
  -Xms4G -Xmx4G \
  -XX:+UseG1GC \
  -XX:MaxGCPauseMillis=200 \
  -XX:+ParallelRefProcEnabled \
  -XX:+DisableExplicitGC \
  -XX:+AlwaysPreTouch \
  -XX:InitiatingHeapOccupancyPercent=15 \
  -XX:G1ReservePercent=20 \
  -XX:+PerfDisableSharedMem \
  -Djava.awt.headless=true \
  -jar /opt/minecraft/server/paper.jar nogui

Restart=on-failure
RestartSec=5

NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=full
ProtectHome=true
ReadWritePaths=$INSTALL_DIR $WORLD_DIR

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable minecraft.service

echo
#ExecStart=/usr/bin/java -Xms$JAVA_XMS -Xmx$JAVA_XMX -jar $INSTALL_DIR/paper.jar nogui
echo "============================================================"
echo "✅ Server base installed (Paper + systemd)."
echo
echo "This script did NOT create server.properties or other configs."
echo "You manage those from your local profile folder and push with rsync."
echo
echo "Remote paths:"
echo "  Server dir: $INSTALL_DIR"
echo "  World dir:  $WORLD_DIR (symlinked into server dir as world/, world_nether/, world_the_end/)"
echo "Service:"
echo "  minecraft.service (enabled; will start when you run mc_sync_up.sh)"
echo "============================================================"
