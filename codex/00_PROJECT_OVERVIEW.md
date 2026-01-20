# Agent Entry

This repo contains scripts and reference configs for running a disposable Paper
Minecraft server on a remote VM, while keeping all state under
`~/minecraft-bloom-server` on the local machine.

## Quick intent
- Push a local profile to a fresh VM, run a session, then pull everything back.
- Avoid persistent remote state; treat the VM as disposable.

## High-signal constraints
- Local profiles are authoritative; remote state is temporary.
- One active profile at a time.
- Worlds live separately from config/plugins on the VM.

## Sensitive data
Do not commit or copy out of this repo:
- `profiles/` (worlds, player data, plugins, ops, whitelist, bans).
- `backups/` (tar archives of worlds/configs).
- Any private keys, IPs, or tokens.

## Key paths (local)
- Profiles: `~/minecraft-bloom-server/profiles/<profile>/`
- Backups: `~/minecraft-bloom-server/backups/`
- Sessions: `~/minecraft-bloom-server/sessions/<id>.session` (local-only)

## Key scripts
- `start_session.sh`: Uploads and runs the VM bootstrap, creates a session file.
- `server_scripts/setup_paper.sh`: Installs Paper and systemd service on the VM.
- `mc_sync_up.sh --session-id <id>`: Push profile and start server.
- `mc_sync_config_restart.sh --session-id <id>`: Update config/plugins only.
- `mc_sync_down_and_backup.sh --session-id <id>`: Pull data and create backup.

## Codex map
- `codex/01_ARCHITECTURE.md`: invariants, data flow, remote layout.
- `codex/02_SCRIPTS_CATALOG.md`: script responsibilities.
- `codex/03_OPERATIONS_RUNBOOK.md`: workflows and ops notes.
- `codex/04_DECISION_LOG.md`: architectural decisions.
- `codex/05_ENVIRONMENT.md`: environment assumptions.
- `codex/06_TASK_RECIPES.md`: short, repeatable task recipes.
