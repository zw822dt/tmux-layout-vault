# tmux-layout-vault

Versioned tmux layouts for log triage, incident review, and archive browsing.
Layouts live in `config/layouts.toml`; `bin/tmux-up` bootstraps a session from
one named layout.

## Why
- Keep repeatable pane commands out of shell history.
- Review layout changes in git instead of copying tmux commands.
- Run a layout without attaching when another client is already active.

## Behavior
- `tmux-up -l` lists layout names and descriptions.
- `tmux-up logs` creates or attaches to session `logs`.
- `tmux-up -n archive` prints the commands without touching tmux.
- Missing layouts, bad pane indexes, and malformed TOML fail non-zero.
- Existing sessions are reused; the script does not kill live sessions.

## Usage
```sh
git clone https://github.com/zw822dt/tmux-layout-vault.git
cd tmux-layout-vault
bin/tmux-up -l
bin/tmux-up -n logs
bin/tmux-up logs
```

The first pane command creates the session. Remaining commands are split into
the same window and the layout is tiled. Set `TMUX_UP_CONFIG` to test another
catalog.

## Layout catalog
Each `[layouts.NAME]` table needs a `description`, plus `nameN` and `cmdN`
pairs. Pane indexes start at 1 and must be contiguous.

## Caveats
- Commands run with the current user and shell environment.
- Paths in pane commands are not expanded by the catalog.
- No network installs; tmux must already be available for non-dry runs.

## Tests
```sh
tests/run.sh
```
This validates TOML, shell syntax, layout lookup, and dry-run output.
