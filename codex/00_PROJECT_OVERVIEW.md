# Agent Entry

This repo contains scripts and reference configs for running a disposable game
server on a remote host, while keeping all state under `~/bloom-game-control`
on the local machine.

## Quick intent
- Push a local profile to a fresh host, run a session, then pull everything back.
- Avoid persistent remote state; treat the host as disposable.
- Support multiple games and multiple providers (cloud VM or LAN machine).

## High-signal constraints
- Local profiles are authoritative; remote state is temporary.
- One active profile at a time per host.
- Game logic is isolated under `games/<game>/`; adding a game means adding a directory.
- Providers are interchangeable; both output an IP to pass to `start_session.sh`.

## Sensitive data
Do not commit or copy out of this repo:
- `profiles/` (worlds, player data, plugins, ops, whitelist, bans).
- `backups/` (tar archives of worlds/configs).
- Any private keys, IPs, or tokens.

## Key paths (local)
- Profiles: `~/bloom-game-control/profiles/<game>/<profile>/`
- Backups: `~/bloom-game-control/backups/<game>/`
- Sessions: `~/bloom-game-control/sessions/<id>.session` (local-only)

## Key scripts
- `providers/upcloud/create.sh`: Provision a cloud VM on UpCloud.
- `providers/local/create.sh`: Validate SSH to a LAN host (no VM creation).
- `start_session.sh`: Upload and run the game setup script on the host, create a session file.
- `games/<game>/setup_server.sh`: Install the game server and systemd unit on the host.
- `bgc_sync_up.sh --session-id <id>`: Push profile and start server.
- `bgc_sync_config_restart.sh --session-id <id>`: Update config/plugins only and restart.
- `bgc_sync_down_and_backup.sh --session-id <id>`: Pull data and create backup.
- `cleanup_session.sh --session-id <id>`: Remove local session file once host is gone.

## Codex map
- `codex/01_ARCHITECTURE.md`: invariants, data flow, remote layout.
- `codex/02_SCRIPTS_CATALOG.md`: script responsibilities.
- `codex/03_OPERATIONS_RUNBOOK.md`: workflows and ops notes.
- `codex/04_DECISION_LOG.md`: architectural decisions.
- `codex/05_ENVIRONMENT.md`: environment assumptions.
- `codex/06_TASK_RECIPES.md`: short, repeatable task recipes.
