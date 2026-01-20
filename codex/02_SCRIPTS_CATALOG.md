# Scripts Catalog

This project consists of a small set of bash scripts with strict responsibilities.

## Remote (runs on VM)
### server_scripts/setup_paper.sh
- Installs dependencies (Java 21, curl, jq, etc.)
- Downloads Paper via PaperMC "fill" v3
- Writes `eula=true`
- Creates `/opt/minecraft/server` and `/srv/minecraft/worlds`
- Symlinks `world`, `world_nether`, `world_the_end` from server dir to world dir
- Creates systemd unit `minecraft.service`
- IMPORTANT: does NOT create `server.properties` or other configs (those are managed by local profile sync)

## Local (runs on your Pop!_OS machine)
### start_session.sh
- Uploads `server_scripts/` to the VM and executes `setup_paper.sh`
- Writes a local `sessions/<id>.session` with remote connection info and profile mapping
- Refuses to start if the profile is already in another session

### mc_sync_up.sh --session-id <id>
- Stops minecraft service (if running)
- Rsyncs:
  - worlds -> `/srv/minecraft/worlds/{world,world_nether,world_the_end}`
  - plugins -> `/opt/minecraft/server/plugins`
  - config files -> `/opt/minecraft/server/`
- Writes `.active_profile` marker on remote
- Fixes ownership so user `minecraft` owns server dir and world dir
- Starts minecraft service

### mc_sync_down_and_backup.sh --session-id <id>
- Stops minecraft service
- Rsyncs worlds/plugins/configs from remote back into the local profile
- Creates a timestamped tar.gz backup in `~/minecraft-bloom-server/backups`
- Leaves service stopped (VM can be destroyed)

### mc_sync_config_restart.sh --session-id <id>
- Stops minecraft service
- Rsyncs only config + plugins (does NOT touch worlds)
- Fixes ownership of server dir
- Starts minecraft service

### cleanup_session.sh --session-id <id>
- Verifies the host is unreachable
- Removes the local session file

### mc_profiles_list.sh
- Lists local profiles with last modified time, size, server.properties present, and plugin jar count
