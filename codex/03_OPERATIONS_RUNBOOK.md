# Operations Runbook

## One-time local setup
1. Create profiles base:
   - `mkdir -p ~/bloom-game-control/profiles/minecraft ~/bloom-game-control/backups/minecraft`
2. Create a profile:
   - `mkdir -p ~/bloom-game-control/profiles/minecraft/creative/{world,world_nether,world_the_end,plugins}`
3. Create `server.properties` in that profile (minimum viable file).
   - See `games/minecraft/templates/creative-server.properties` for a starter.

## Session workflow

### Option A: Cloud VM (UpCloud)
```bash
./providers/upcloud/create.sh --hostname mc-vm --ssh-key ~/.ssh/id_ed25519.pub
# Copy UUID and IP from output, then:
./start_session.sh --id <uuid> --ip <ip> --profile creative --game minecraft
./bgc_sync_up.sh --session-id <uuid>
```

### Option B: LAN machine
```bash
./providers/local/create.sh --hostname my-laptop --ip 192.168.1.42
# Verify output is OK, then:
./start_session.sh --id my-laptop --ip 192.168.1.42 --profile creative --game minecraft
./bgc_sync_up.sh --session-id my-laptop
```

### Mid-session: change config/plugins without touching world
```bash
./bgc_sync_config_restart.sh --session-id <id>
```

### Evening: end session + backup
```bash
./bgc_sync_down_and_backup.sh --session-id <id>
# Destroy VM (if cloud) or stop the game server manually (if LAN)
./cleanup_session.sh --session-id <id>
```

## Logs and status
On host:
- `journalctl -u minecraft.service -f`
- `systemctl status minecraft.service`

## RCON / commands note
Reload is discouraged; use stop/start.

## Common issues
### Paper can't write ops.json / whitelist.json
Cause: rsynced files owned by login user, not `minecraft`.
Fix on host:
- `sudo chown -R minecraft:minecraft /opt/minecraft/server`
Then restart service.

Prevent: ensure scripts chown server dir after sync.

## Adding a new game
1. Create `games/<game>/` with: `game.conf`, `setup_server.sh`, `sync_up.sh`, `sync_down.sh`, `sync_config.sh`
2. Implement the function interface: `game_sync_up`, `game_sync_down`, `game_sync_config`
3. Test with: `./start_session.sh --id <id> --ip <ip> --profile <profile> --game <game>`

## Git hygiene
- Keep secrets and personal data out of git (profiles, backups, world data, and any private keys or IPs).
- Review `git status` before commits; only commit scripts, templates, and docs.
- If you must track a local-only change, use `git update-index --assume-unchanged` or keep it untracked.
