# Minecraft Bloom Server

Run a disposable Paper Minecraft server on a remote VM while keeping all world
data and configs under `~/minecraft-bloom-server` on your local machine.

## What this repo includes
- VM bootstrap script for Paper + systemd.
- Profile sync scripts for push, config-only updates, and pull+backup.
- A sample `server.properties` template.
- Operational notes under `codex/`.

## Quick start
1. Bootstrap a fresh VM + session:
   - `./start_session.sh --id <session_id> --ip <vm-ip> --profile <profile>`
2. Start a profile:
   - `./mc_sync_up.sh --session-id <session_id>`
3. Clean up when the VM is gone:
   - `./cleanup_session.sh --session-id <session_id>`

## Key paths
- Profiles: `~/minecraft-bloom-server/profiles/<profile>/`
- Backups: `~/minecraft-bloom-server/backups/`
- Sessions: `~/minecraft-bloom-server/sessions/<id>.session` (local-only)

## License
MIT. See `LICENSE`.
