# Scripts Catalog

This project uses a two-layer structure: game-agnostic top-level dispatchers
plus game-specific implementations under `games/<game>/`.

---

## Providers (run locally to provision or verify a host)

### providers/upcloud/create.sh
- Provisions a new UpCloud VM via `upctl`
- Waits for the server to start, then prints UUID and public IPv4
- Prints a `start_session.sh` next-steps hint

### providers/local/create.sh
- Validates SSH connectivity to an existing LAN host (no VM created)
- Takes `--hostname`, `--ip`, optional `--user`, `--port`, `--ssh-key`, `--game`
- Prints a `start_session.sh` next-steps hint

---

## Core scripts (run locally)

### start_session.sh
- Takes `--id`, `--ip`, `--profile`, `--game` (default: minecraft)
- Uploads `games/<game>/` to the host at `/opt/bgc/games/<game>/`
- Runs `games/<game>/setup_server.sh` on the host via SSH (sudo)
- Writes `sessions/<id>.session` with connection info, profile, and GAME

### cleanup_session.sh
- Verifies the host is unreachable (refuses to delete if reachable)
- Removes the local `sessions/<id>.session` file

---

## Top-level sync dispatchers (run locally)

Each dispatcher:
1. Loads the session (which sources `games/$GAME/game.conf`)
2. Builds SSH/rsync options
3. Sources `games/$GAME/sync_{up,down,config}.sh`
4. Calls the corresponding `game_sync_*()` function

### bgc_sync_up.sh --session-id <id>
Calls `game_sync_up()` from the game's `sync_up.sh`.

### bgc_sync_down_and_backup.sh --session-id <id>
Calls `game_sync_down()` from the game's `sync_down.sh`.

### bgc_sync_config_restart.sh --session-id <id>
Calls `game_sync_config()` from the game's `sync_config.sh`.

### bgc_profiles_list.sh [game]
Lists all local profiles under `$BGC_PROFILES_BASE` (default: `~/bloom-game-control/profiles`),
grouped by game. Pass a game name as an optional argument to filter.

---

## Game interface: games/<game>/

Each game directory must contain:

| File | Purpose |
|---|---|
| `game.conf` | Sets `CONFIG_FILES`, default remote paths and service name |
| `setup_server.sh` | Installs the game server + systemd unit on the host |
| `sync_up.sh` | Defines `game_sync_up()` |
| `sync_down.sh` | Defines `game_sync_down()` |
| `sync_config.sh` | Defines `game_sync_config()` |

Optional: `templates/` for starter config files.

### Currently implemented: games/minecraft/
- `game.conf`: CONFIG_FILES list, `/opt/minecraft/server`, `/srv/minecraft/worlds`, `minecraft.service`
- `setup_server.sh`: Installs Java 21, downloads Paper via PaperMC API, creates `minecraft` system user,
  sets up directory layout with symlinks, creates `minecraft.service` systemd unit
- `sync_up.sh` → `game_sync_up()`: stops service, rsyncs worlds/plugins/configs up, fixes ownership, starts service
- `sync_down.sh` → `game_sync_down()`: stops service, rsyncs everything down, creates `<profile>-<ts>.tar.gz` backup
- `sync_config.sh` → `game_sync_config()`: stops service, rsyncs only config+plugins, fixes ownership, starts service

---

## Shared library: lib.sh
Sourced by all scripts. Provides:
- `load_session()`: loads session file, sets GAME (default: minecraft), sources `games/$GAME/game.conf`
- `build_ssh_opts()`: builds `SSH_OPTS` and `RSYNC_SSH` arrays
- `session_file_for_id()`, `session_get_field()`: session file helpers
- `die()`, `log()`, `need_cmd()`, `require_var()`: utility helpers

