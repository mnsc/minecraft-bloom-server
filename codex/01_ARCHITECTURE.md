# Architecture & Invariants

## Invariants (do not break)
1. Host is disposable; local machine is authoritative.
2. Profiles are authoritative: data flows local -> host at start, host -> local at end.
3. Game logic is isolated: each game lives in `games/<game>/` and is self-contained.
4. Providers are interchangeable: both output an IP/hostname to pass to `start_session.sh`.
5. Sync mechanism is rsync; avoid adding stateful services/databases.
6. One active profile per session/host; multiple sessions are allowed in parallel.

## Directory layout (local)
Default base: `~/bloom-game-control/`

- Profiles: `~/bloom-game-control/profiles/<game>/<profile>/`
- Backups:  `~/bloom-game-control/backups/<game>/`
- Sessions: `~/bloom-game-control/sessions/`

Example (Minecraft):
`~/bloom-game-control/profiles/minecraft/creative/`
- `world/`
- `world_nether/`
- `world_the_end/`
- `plugins/`
- `server.properties`
- `paper-global.yml` (optional; generated after first run)
- `paper-world-defaults.yml` (optional)
- `spigot.yml` (optional)
- `bukkit.yml` (optional)
- `ops.json`, `whitelist.json`, etc.

## Providers
- `providers/upcloud/create.sh`: provisions a cloud VM, prints IP + UUID.
- `providers/local/create.sh`: validates SSH to an existing LAN host, prints IP.

Both output a "Next steps: ./start_session.sh --id ... --ip ..." footer.

## Game structure
Each game lives in `games/<game>/`:
- `game.conf`: defines `CONFIG_FILES`, default remote paths and service name.
- `setup_server.sh`: installs the game server and systemd unit on the host.
- `sync_up.sh`: defines `game_sync_up()` — push profile, start service.
- `sync_down.sh`: defines `game_sync_down()` — pull data, create backup.
- `sync_config.sh`: defines `game_sync_config()` — push config/plugins only, restart.
- `templates/`: optional starter config templates.

## Remote runtime (Minecraft example)
- Game server runs as systemd unit `minecraft.service`
- Service user is `minecraft` (system user, no login)
- Game scripts are uploaded to `/opt/bgc/games/<game>/` during session init

## Data flow
- Start of session:
  - `providers/<provider>/create.sh` provisions or verifies the host
  - `start_session.sh` uploads `games/<game>/` to the host, runs `setup_server.sh`, writes session file
  - `bgc_sync_up.sh` pushes profile and starts service
- Mid-session:
  - `bgc_sync_config_restart.sh` updates config/plugins only and restarts
- End of session:
  - `bgc_sync_down_and_backup.sh` stops, pulls, and archives
  - Host is destroyed (or just vacated for LAN hosts)
  - `cleanup_session.sh` removes the local session file

## Minecraft-specific remote layout
```
/opt/minecraft/server/          # Config, plugins, jar (MCSRV_REMOTE_SERVER_DIR)
  paper.jar
  eula.txt
  server.properties
  plugins/
  world  -> /srv/minecraft/worlds/world          # symlink
  world_nether -> /srv/minecraft/worlds/world_nether
  world_the_end -> /srv/minecraft/worlds/world_the_end

/srv/minecraft/worlds/          # Actual world data (MCSRV_REMOTE_WORLD_DIR)
  world/
  world_nether/
  world_the_end/
```

## Known footgun: ownership after rsync
If configs are rsynced as a login user into `/opt/minecraft/server`, Paper (running
as user `minecraft`) can fail writing `ops.json`, `whitelist.json`, etc. Fix by
ensuring scripts `chown -R minecraft:minecraft /opt/minecraft/server` after syncing.
