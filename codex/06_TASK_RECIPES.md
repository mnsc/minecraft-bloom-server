# Task Recipes

Short, repeatable flows for common tasks. Keep this file current as scripts
change.

## New VM + start a profile
1. `./setup_host.sh <vm-ip> ubuntu`
2. `source ~/.mc_remote_env`
3. `./mc_sync_up.sh <profile>`

## Config/plugin-only update
1. `source ~/.mc_remote_env`
2. `./mc_sync_config_restart.sh <profile>`

## End session + backup
1. `source ~/.mc_remote_env`
2. `./mc_sync_down_and_backup.sh <profile>`
3. Destroy VM

## Troubleshoot permissions
If Paper cannot write ops/whitelist:
- `sudo chown -R minecraft:minecraft /opt/minecraft/server`
- Restart service
