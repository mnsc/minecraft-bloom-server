# Decisions Log

## Why rsync, not tar/scp?
- rsync is incremental and faster across sessions
- easier to learn and diagnose
- works well with profile directories

## Why systemd, not screen/tmux?
- predictable lifecycle and logging
- easy start/stop
- fits ephemeral VM model

## Why world data lives directly in the server dir? (Minecraft)
- simpler: no symlinks, no separate path to manage
- one server = one session = one world; no need to swap worlds at runtime
- rsync targets `$MCSRV_REMOTE_SERVER_DIR/world*` directly, matching the local profile layout

## Why no server.properties on VM setup?
- profiles are authoritative
- avoids drift between VM and local config

## 2026-04-12
- Decision: Generalize repo from minecraft-bloom-server to bloom-game-control.
- Status: accepted
- Rationale: The ephemeral-server pattern is not Minecraft-specific. Same
  rsync/session mechanism works for any self-hosted game server.
- Consequences: All scripts renamed mc_* -> bgc_*. Game logic extracted to
  games/<game>/. Providers abstracted to providers/<provider>/create.sh.
  Session files gain GAME= field (backward compat: defaults to minecraft).
  Profiles and backups namespaced by game.

## 2026-04-12
- Decision: LAN machines are first-class providers alongside cloud VMs.
- Status: accepted
- Rationale: Often it is faster/cheaper to run a game server on a spare
  laptop or desktop on the local network, while still wanting the same
  profile-push/pull workflow.
- Consequences: providers/local/create.sh validates SSH connectivity only;
  no VM creation step. Interface is identical to cloud providers.

## 2026-04-12
- Decision: Game interface uses sourced shell functions (game_sync_up, etc.)
  rather than subprocesses.
- Status: accepted
- Rationale: Functions share the already-loaded session env (SSH opts, paths)
  without re-parsing or re-loading. Simpler than passing env via export.
- Consequences: Game scripts must not set -e at the top level (the dispatcher
  sets it); they define functions only.

## 2026-06-23
- Decision: Drop `world_nether/` and `world_the_end/` as separate sync targets.
- Status: accepted
- Rationale: Paper stores all dimensions under a single `world/` directory
  (`world/dimensions/minecraft/the_nether/`, etc.). The separate directories
  never exist on disk, causing rsync to fail on every sync-down.
- Consequences: Only `world/` is rsynced. Local profiles and backups no longer
  include `world_nether/` or `world_the_end/`. `setup_server.sh` only pre-creates `world/`.

## 2026-06-20
- Decision: Remove separate world dir and symlinks for Minecraft; store world data directly in the server dir.
- Status: accepted
- Rationale: One server = one session = one world. The separation added complexity
  (symlinks, a second path variable `MCSRV_REMOTE_WORLD_DIR`, a second remote dir) with no
  practical benefit. PaperMC also fails to start when `./world` is a symlink on some
  copy-on-write filesystems.
- Consequences: `MCSRV_REMOTE_WORLD_DIR` removed from `game.conf` and all sync scripts.
  World dirs (`world/`, `world_nether/`, `world_the_end/`) live directly under
  `MCSRV_REMOTE_SERVER_DIR`. `--world-dir` flag removed from `start_session.sh`.

# Decision Log

Use this log to capture decisions that change repo structure, data flow, or
operational assumptions.

## Template
- Date: YYYY-MM-DD
- Decision:
- Status: accepted | superseded | deprecated
- Rationale:
- Consequences:

## 2026-01-18
- Decision: Treat `codex/` as the agent instruction hub, not an ops-only folder.
- Status: accepted
- Rationale: Keeps guidance actionable for humans and agents; reduces confusion.
- Consequences: Codex docs are task-oriented and include safety guidance.

## 2026-01-18
- Decision: Introduce local-only session files to bind a profile to a specific VM (1-to-1).
- Status: accepted
- Rationale: Enables parallel servers without env collisions; makes targeting explicit.
- Consequences: `sessions/` is gitignored; sync scripts require `--session-id`.
