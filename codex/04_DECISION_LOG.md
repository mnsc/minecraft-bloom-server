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
