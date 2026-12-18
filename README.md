# Tibor Configuration Files

Nushell, starship and dev-tool config for macOS (work) and Ubuntu (home). Windows is not supported.

## Quick start

```bash
gh repo clone bbrrck/config ~/anywhere/config   # any location works
cd ~/anywhere/config
./install.sh                          # asks what to set up
./install.sh --work --no-herdr        # or answer up front, e.g. work machine without herdr
```

Then remove any `source ... _config.nu` line from your nushell config (`nu -c 'print $nu.config-path'`) and open a new shell. Nothing else needs a `source` line.

## Flags

Each choice has an on and an off flag. Anything you don't pass is asked interactively; with no terminal the default applies (work: no, herdr: yes, skillshare: yes, install: yes). The last flag wins.

| Flag | Effect |
| --- | --- |
| `--install` / `--no-install` | Install what the other choices need, or only report it missing. Asked last, after listing what is missing. Base tools always; `--herdr` adds herdr app + core (official installer); `--skillshare` adds the skillshare CLI and, on macOS, the desktop app. Default: yes. |
| `--work` / `--no-work` | Also load `nu/work/*.nu`, and copy `nu/work/secrets.template.nu` to `secrets.nu` in the nushell autoload dir (only if absent, chmod 600). |
| `--skillshare` / `--no-skillshare` | Use skillshare: with `--install`, installs the CLI (brew on macOS, its install script on Linux) and the desktop app (brew cask on macOS; on Linux a download link is printed). With `--herdr` it also installs the Herdr panel. |
| `--herdr` / `--no-herdr` | Symlink `herdr/config.toml` to `~/.config/herdr/`; render `herdr/core.template.toml` and `herdr/app.template.json` into `~/.config/herdr-core/` and `~/.config/herdr-app/` (fills in the `nu` path and sound paths); if the skillshare CLI is present, install its Herdr panel via `skillshare plugin add` (with herdr-app open it adds the panel to a `<layout>-skillshare` copy of the active layout). herdr-app rewrites its own settings, so an existing real `settings.json` is kept; delete it to re-render. |
| `-y` / `--yes` | Ask nothing: every choice not given as a flag takes its default. Same as running without a terminal, so `./install.sh -y --work` is a full unattended run. |
| `--force` | Overwrite existing real files that setup would otherwise keep or stop on: `~/.config/herdr-core/config.toml`, `~/.config/herdr-app/settings.json`, `~/.config/herdr/config.toml`, `~/.config/starship.toml`. Never touches `secrets.nu`. No backup is made. |
| `--projects DIR` | Where repos live (default `~/Projects`). Stored as `$env.PROJECTS_DIR`. |

Re-running is safe. Setup removes the links it made before, then relinks, so re-running with `--no-work` turns the work modules off. It also regenerates the zoxide/starship init, so re-run after upgrading either.

## Layout

```
install.sh                  bootstrap, install deps, link, generate
starship/starship.toml    -> ~/.config/starship.toml
nu/core.nu                always: PATH, banner, ? helpers, reload, via-load
nu/dev.nu                 always: gw worktree cmds, git/python aliases, codechecks
nu/work/env.nu            --work: work env vars, admire/par, claude-sol
nu/work/azure.nu          --work: az-admin / az-me profiles, ADLS helpers
nu/work/databricks.nu     --work: dbx commands and aliases
nu/work/secrets.template.nu    --work: copied to autoload/secrets.nu, never committed
herdr/config.toml         --herdr: linked to ~/.config/herdr/config.toml
herdr/core.template.toml  --herdr: rendered to ~/.config/herdr-core/config.toml
herdr/app.template.json   --herdr: rendered to ~/.config/herdr-app/settings.json
assets/sounds/            attention sounds referenced by the herdr app settings
```

Setup links the modules into nushell's autoload dir (`nu -c 'print $nu.user-autoload-dirs.0'`, usually `~/.config/nushell/autoload`). Machine-local values go in `autoload/00-local.nu`, which setup generates: `$env.CONFIG_REPO` (this repo) and `$env.PROJECTS_DIR`.

## Dependencies

| Dep | Required | macOS | Ubuntu |
| --- | --- | --- | --- |
| nushell | yes | brew | apt (fury repo) |
| git, gh | yes | brew | apt |
| starship | yes | brew | official install script |
| zoxide | yes | brew | apt |
| uv | yes (python aliases, codechecks) | brew | astral installer |
| just | optional (`j` alias) | brew | apt |
| azure-cli, databricks CLI, terraform | `--work` only | brew | vendor installers (not automated; setup reports them missing) |
| herdr (`herdr-app`, `herdr-core`) | `--herdr` | herdr.dev installer (app in `~/Applications`) | herdr.dev installer (`~/.local/bin`) |
| skillshare (CLI, desktop app) | `--skillshare` | brew (CLI + cask) | install script (CLI); app is a manual download |
| hammerspoon | optional, macOS only | not touched | n/a |

## Expected directory layout

Work commands (`admire`/`adm`, `par`) run from `$PROJECTS_DIR`:

```
$PROJECTS_DIR/zna-predictive-analytics/dna-packages/admire
```

## Conventions

- Env vars `SCREAMING_SNAKE_CASE`; commands `kebab-case`.
- `const` for module-level constants. `let` is not visible inside `def`.
- OS branches only via `$nu.os-info.name`. No literal `~` in paths; use `$nu.home-dir`.
- Machine-specific paths come from `$env.CONFIG_REPO` and `$env.PROJECTS_DIR`, never hardcoded.

## Certificates

Work only. See `certificates/README.md`. `nu/work/env.nu` uses `certificates/certs.pem` when it exists.
