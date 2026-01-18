# Operations Runbook

## One-time local setup
1. Create profiles base:
   - `mkdir -p ~/minecraft-bloom-server/profiles ~/minecraft-bloom-server/backups`
2. Create a profile:
   - `mkdir -p ~/minecraft-bloom-server/profiles/creative/{world,world_nether,world_the_end,plugins}`
3. Create `server.properties` in that profile (minimum viable file).

## Session workflow

### Morning: new VM
On local:
1. Bootstrap VM:
   - `./setup_host.sh <vm-ip> ubuntu`
2. Load env:
   - `source ~/.mc_remote_env`
3. Start server with profile:
   - `./mc_sync_up.sh creative`

### Mid-session: change config/plugins without touching world
- `./mc_sync_config_restart.sh creative`

### Evening: end session + backup
- `./mc_sync_down_and_backup.sh creative`
Then destroy VM.

## Logs and status
On VM:
- `journalctl -u minecraft.service -f`
- `systemctl status minecraft.service`

## RCON / commands note
Reload is discouraged; use stop/start.

## Common issues
### Paper can't write ops.json / whitelist.json
Cause: rsynced files owned by login user, not `minecraft`.
Fix on VM:
- `sudo chown -R minecraft:minecraft /opt/minecraft/server`
Then restart service.

Prevent: ensure scripts chown server dir after sync.

## Git hygiene
- Keep secrets and personal data out of git (profiles, backups, world data, and any private keys or IPs).
- Review `git status` before commits; only commit scripts, templates, and docs.
- If you must track a local-only change, use `git update-index --assume-unchanged` or keep it untracked.
