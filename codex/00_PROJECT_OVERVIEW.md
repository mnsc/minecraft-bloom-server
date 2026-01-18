# Project Overview

This repo contains the scripts and reference configs for running a disposable Paper
Minecraft server on a remote VM, while keeping all world data and config profiles
authoritative on your local machine at `~/minecraft-bloom-server`.

## What it does
- Bootstraps a fresh VM with Paper + systemd.
- Syncs a local profile up to the VM to start a session.
- Syncs the VM back down and creates a local backup at end of session.
- Supports a config-only sync + restart without touching world data.

## Key paths (local)
- Profiles: `~/minecraft-bloom-server/profiles/<profile>/`
- Backups: `~/minecraft-bloom-server/backups/`

## Key scripts
- `setup_host.sh`: Uploads and runs the VM bootstrap.
- `setup_paper.sh`: Installs Paper and systemd service on the VM.
- `mc_sync_up.sh <profile>`: Push profile and start server.
- `mc_sync_config_restart.sh <profile>`: Update config/plugins only.
- `mc_sync_down_and_backup.sh <profile>`: Pull data and create backup.

## Core assumptions
- The VM is disposable; local profiles are the source of truth.
- One active profile at a time.
- Worlds are stored separately from config/plugins on the VM.
