# Task Recipes

Short, repeatable flows for common tasks. Keep this file current as scripts
change.

## New VM + start a profile
1. `./start_session.sh --id <session_id> --ip <vm-ip> --profile <profile>`
2. `./mc_sync_up.sh --session-id <session_id>`

## Config/plugin-only update
1. `./mc_sync_config_restart.sh --session-id <session_id>`

## End session + backup
1. `./mc_sync_down_and_backup.sh --session-id <session_id>`
2. Destroy VM

## Cleanup session file
1. `./cleanup_session.sh --session-id <session_id>`

## Troubleshoot permissions
If Paper cannot write ops/whitelist:
- `sudo chown -R minecraft:minecraft /opt/minecraft/server`
- Restart service
