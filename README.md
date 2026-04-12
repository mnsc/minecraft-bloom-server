# bloom-game-control

Run a disposable game server on a remote host (cloud VM or LAN machine) while
keeping all world data and configs under `~/bloom-game-control` on your local
machine.

## What this repo includes
- Provider scripts for UpCloud cloud VMs and existing LAN machines.
- A game plugin system: drop a `games/<game>/` directory to support any game.
- Profile sync scripts: push, config-only update, and pull+backup.
- Minecraft support out of the box (`games/minecraft/`).
- Operational notes under `codex/`.

## Quick start

### Cloud VM (UpCloud)
```bash
./providers/upcloud/create.sh --hostname my-server --ssh-key ~/.ssh/id_ed25519.pub
./start_session.sh --id <uuid> --ip <vm-ip> --profile <profile> --game minecraft
./bgc_sync_up.sh --session-id <uuid>
```

### LAN machine
```bash
./providers/local/create.sh --hostname my-laptop --ip <lan-ip>
./start_session.sh --id my-laptop --ip <lan-ip> --profile <profile> --game minecraft
./bgc_sync_up.sh --session-id my-laptop
```

### End session
```bash
./bgc_sync_down_and_backup.sh --session-id <id>
# Destroy VM or vacate LAN host
./cleanup_session.sh --session-id <id>
```

## Key paths
- Profiles: `~/bloom-game-control/profiles/<game>/<profile>/`
- Backups:  `~/bloom-game-control/backups/<game>/`
- Sessions: `~/bloom-game-control/sessions/<id>.session` (local-only)

## Adding a new game
Create `games/<game>/` with:
- `game.conf` — CONFIG_FILES, default remote paths/service name
- `setup_server.sh` — install game + systemd unit on host
- `sync_up.sh` — define `game_sync_up()`
- `sync_down.sh` — define `game_sync_down()`
- `sync_config.sh` — define `game_sync_config()`

See `codex/06_TASK_RECIPES.md` for the full recipe.

## License
MIT. See `LICENSE`.
