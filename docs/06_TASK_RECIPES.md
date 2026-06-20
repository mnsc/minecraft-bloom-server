# Task Recipes

Short, repeatable flows for common tasks.

## Provision + start (UpCloud VM)
```bash
./providers/upcloud/create.sh --hostname mc-vm --ssh-key ~/.ssh/id_ed25519.pub
./start_session.sh --id <uuid> --ip <ip> --profile <profile> --game minecraft
./bgc_sync_up.sh --session-id <uuid>
```

## Provision + start (LAN machine)
```bash
./providers/local/create.sh --hostname my-machine --ip <lan-ip>
./start_session.sh --id my-machine --ip <lan-ip> --profile <profile> --game minecraft
./bgc_sync_up.sh --session-id my-machine
```

## Config/plugin-only update
```bash
./bgc_sync_config_restart.sh --session-id <id>
```

## End session + backup
```bash
./bgc_sync_down_and_backup.sh --session-id <id>
# Destroy VM or vacate LAN host
./cleanup_session.sh --session-id <id>
```

## List all local profiles
```bash
./bgc_profiles_list.sh          # all games
./bgc_profiles_list.sh minecraft  # filter by game
```

## Troubleshoot permissions (Minecraft)
If Paper cannot write ops/whitelist:
```bash
sudo chown -R minecraft:minecraft /opt/minecraft/server
sudo systemctl restart minecraft.service
```

## Add a new game
1. `mkdir -p games/<game>/templates`
2. Create `games/<game>/game.conf` — set `CONFIG_FILES` and default remote paths
3. Create `games/<game>/setup_server.sh` — install game + systemd unit on host
4. Create `games/<game>/sync_up.sh` — define `game_sync_up()`
5. Create `games/<game>/sync_down.sh` — define `game_sync_down()`
6. Create `games/<game>/sync_config.sh` — define `game_sync_config()`
7. Test: `./start_session.sh --id test --ip <ip> --profile <profile> --game <game>`

