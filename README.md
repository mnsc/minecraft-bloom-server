# Minecraft Bloom Server

Run a disposable Paper Minecraft server on a remote VM while keeping all world
data and configs under `~/minecraft-bloom-server` on your local machine.

## What this repo includes
- VM bootstrap script for Paper + systemd.
- Profile sync scripts for push, config-only updates, and pull+backup.
- A sample `server.properties` template.
- Operational notes under `codex/`.

## Quick start
1. Bootstrap a fresh VM:
   - `./setup_host.sh <vm-ip> ubuntu`
2. Load connection vars:
   - `source ~/.mc_remote_env`
3. Start a profile:
   - `./mc_sync_up.sh <profile>`

## Key paths
- Profiles: `~/minecraft-bloom-server/profiles/<profile>/`
- Backups: `~/minecraft-bloom-server/backups/`

## License
MIT. See `LICENSE`.
