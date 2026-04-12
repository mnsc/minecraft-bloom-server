# Environment & Assumptions

## Local machine
- Pop!_OS (Ubuntu derivative)
- bash, rsync, ssh installed
- profiles in `~/bloom-game-control/profiles/<game>/`

## Remote host
- Ubuntu Server 24.04 (cloud VM or LAN machine)
- systemd
- Game-specific dependencies installed by `games/<game>/setup_server.sh`
- For Minecraft: Java 21, game server runs as user `minecraft`

## Ports (Minecraft)
- Minecraft: 25565/tcp

## Adding more games
- No core script changes needed.
- Drop a new `games/<game>/` directory implementing the standard interface.
- The new game is immediately usable via `--game <game>` in `start_session.sh`.

