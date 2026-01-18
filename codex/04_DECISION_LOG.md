# Decisions Log

## Why rsync, not tar/scp?
- rsync is incremental and faster across sessions
- easier to learn and diagnose
- works well with profile directories

## Why systemd, not screen/tmux?
- predictable lifecycle and logging
- easy start/stop
- fits ephemeral VM model

## Why separate world dir?
- keeps world data isolated from other server artifacts
- makes "config-only updates" safe and fast
- reduces accidental deletion risk

## Why no server.properties on VM setup?
- profiles are authoritative
- avoids drift between VM and local config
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
