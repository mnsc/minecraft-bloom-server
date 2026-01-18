# Architecture & Invariants

## Invariants (do not break)
1. VM is disposable; local machine is authoritative.
2. Profiles are authoritative: data flows local -> VM at start, VM -> local at end.
3. Worlds and config/plugins are separated:
   - Worlds: `/srv/minecraft/worlds`
   - Config/plugins: `/opt/minecraft/server`
4. Sync mechanism is rsync; avoid adding stateful services/databases.
5. One active profile at a time.

## Directory layout (local)
Default:
- Profiles base: `~/minecraft-bloom-server/profiles/`
- Backups: `~/minecraft-bloom-server/backups/`

Example:
`~/minecraft-bloom-server/profiles/creative/`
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

## Remote runtime
- Paper runs as systemd unit `minecraft.service`
- Service user is `minecraft` (system user, no login)

## Data flow
- Morning:
  - `setup_host.sh` copies `setup_paper.sh` to VM and runs it
  - `source ~/.mc_remote_env` source environment variables for scripts
  - `mc_sync_up.sh <profile>` pushes profile and starts service
- Evening:
  - `mc_sync_down_and_backup.sh <profile>` stops, pulls, and archives
- Mid-session:
  - `mc_sync_config_restart.sh <profile>` updates config/plugins only and restarts

## Known footgun: ownership after rsync
If configs are rsynced as a login user (UID 1000) into `/opt/minecraft/server`, Paper (running as user `minecraft`) can fail writing `ops.json`, `whitelist.json`, etc. Fix by ensuring scripts `chown -R minecraft:minecraft /opt/minecraft/server` after syncing.
