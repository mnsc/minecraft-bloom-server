# Agent Instructions

**Before making any changes to this repo, read `/docs` in full.**

The docs directory is the authoritative reference for architecture, script
responsibilities, operational assumptions, and the history of decisions. Acting
without reading them risks breaking invariants or re-introducing patterns that
were deliberately removed.

## Doc map

| File | What it covers |
|---|---|
| `docs/00_PROJECT_OVERVIEW.md` | Intent, constraints, key paths and scripts |
| `docs/01_ARCHITECTURE.md` | Invariants, data flow, remote layout, directory structure |
| `docs/02_SCRIPTS_CATALOG.md` | Every script's responsibility and interface |
| `docs/03_OPERATIONS_RUNBOOK.md` | Step-by-step workflows for common operations |
| `docs/04_DECISION_LOG.md` | Why things are the way they are; superseded decisions included |
| `docs/05_ENVIRONMENT.md` | Local and remote environment assumptions |
| `docs/06_TASK_RECIPES.md` | Short, copy-paste recipes for common tasks |

## Key invariants (summary — see `01_ARCHITECTURE.md` for full list)

- **Local is authoritative.** Profiles flow local → remote at start, remote → local at end.
- **One active profile per host.** No world-swapping at runtime.
- **Game logic is isolated.** All game-specific code lives in `games/<game>/`; core scripts are game-agnostic.
- **Host is disposable.** Remote state is temporary; never rely on it persisting.
- **Sync is rsync.** Do not introduce stateful services or databases.

## When to update the docs

Update the relevant doc(s) whenever you:
- Change a script's interface, flags, or behaviour
- Add or remove a game, provider, or path variable
- Make a structural decision that future contributors need to understand
- Supersede a previous decision (add a new entry to `04_DECISION_LOG.md`; do not delete the old one)
