#!/usr/bin/env bash
# One-shot setup for this config (macOS or Ubuntu). Idempotent: re-run after changing
# choices, moving the repo, or upgrading zoxide/starship.
# Usage: ./install.sh [--[no-]work] [--[no-]herdr] [--[no-]skillshare] [--[no-]install] [--force] [-y|--yes] [--projects DIR]
# A choice with neither flag is asked interactively; without a terminal the default is used
# (work: no, herdr: yes, skillshare: yes, install: yes). --install installs whatever the other
# choices need (herdr app + core, skillshare CLI + app) plus the base tools.
# -y/--yes asks nothing and takes the defaults for every choice not given as a flag.
# --force overwrites existing real config files (herdr settings, starship.toml, ...) that
# would otherwise be kept or abort the run. secrets.nu is never overwritten.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
INSTALL="" WORK="" HERDR="" SKILLSHARE=""   # empty = not decided yet, ask
PROJECTS="$HOME/Projects"
FORCE=0 YES=0

while [ $# -gt 0 ]; do
    case "$1" in
        --install) INSTALL=1 ;;   --no-install) INSTALL=0 ;;
        --work) WORK=1 ;;         --no-work) WORK=0 ;;
        --herdr) HERDR=1 ;;       --no-herdr) HERDR=0 ;;
        --skillshare) SKILLSHARE=1 ;; --no-skillshare) SKILLSHARE=0 ;;
        --force) FORCE=1 ;;
        -y|--yes) YES=1 ;;
        --projects) PROJECTS="${2:?--projects needs a directory}"; shift ;;
        -h|--help) sed -n '2,/^set /{/^set /!p}' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $1 (try --help)" >&2; exit 2 ;;
    esac
    shift
done
case "$PROJECTS" in "~"|"~/"*) PROJECTS="$HOME${PROJECTS#\~}" ;; esac
case "$PROJECTS" in /*) ;; *) PROJECTS="$PWD/$PROJECTS" ;; esac

# ---------------------------------------------------------------- output helpers
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    B=$'\033[1m' D=$'\033[2m' R=$'\033[31m' G=$'\033[32m' Y=$'\033[33m' C=$'\033[36m' X=$'\033[0m'
else
    B="" D="" R="" G="" Y="" C="" X=""
fi
rule() { printf '%s' "$D"; printf '%*s' "${1:-60}" '' | sed 's/ /─/g'; printf '%s\n' "$X"; }
step() { printf '\n%s▸ %s%s\n' "$B$C" "$1" "$X"; }
ok()   { printf '  %s✓%s %-16s %s%s%s\n' "$G" "$X" "$1" "$D" "${2:-}" "$X"; }
skip() { printf '  %s○%s %-16s %s%s%s\n' "$D" "$X" "$1" "$D" "${2:-}" "$X"; }
warn() { printf '  %s!%s %-16s %s\n' "$Y" "$X" "$1" "${2:-}"; }
bad()  { printf '  %s✗%s %-16s %s\n' "$R" "$X" "$1" "${2:-}"; }
die()  { printf '\n%s✗ error:%s %s\n' "$B$R" "$X" "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
run()  { printf '  %s$ %s%s\n' "$D" "$*" "$X"; "$@"; }

DEFAULTED=""   # choices taken from defaults because there was no terminal
ROWS=()   # summary rows: "name|state|detail"
sum_add() { ROWS+=("$1|$2|$3"); }

ask() { # var question default(0|1) flag
    local var="$1" q="$2" def="$3" ans hint="y/N"
    [ -z "${!var}" ] || return 0
    [ "$def" = 1 ] && hint="Y/n"
    if [ -t 0 ] && [ "$YES" != 1 ]; then
        printf '  %s?%s %s %s[%s]%s ' "$C" "$X" "$q" "$D" "$hint" "$X"
        read -r ans || ans=""
        case "$ans" in [yY]*) printf -v "$var" 1 ;; [nN]*) printf -v "$var" 0 ;; *) printf -v "$var" '%s' "$def" ;; esac
    else
        printf -v "$var" '%s' "$def"
        DEFAULTED="$DEFAULTED $var"
    fi
}

# ---------------------------------------------------------------- banner
OS="$(uname -s)"
case "$OS" in
    Darwin) PM=brew ;;
    Linux) have apt-get || die "Linux without apt-get is not supported"; PM=apt ;;
    *) die "unsupported OS: $OS" ;;
esac

printf '\n%s╭────────────────────────────────────────────╮%s\n' "$B$C" "$X"
printf '%s│%s  %sconfig install%s                            %s│%s\n' "$B$C" "$X" "$B" "$X" "$B$C" "$X"
printf '%s╰────────────────────────────────────────────╯%s\n' "$B$C" "$X"
printf '  %s%-8s%s %s (%s)\n' "$D" "repo" "$X" "$REPO" "$OS"
printf '  %s%-8s%s %s\n' "$D" "projects" "$X" "$PROJECTS"
[ "$FORCE" != 1 ] || printf '  %s%-8s%s %sexisting config files will be overwritten%s\n' "$D" "force" "$X" "$Y" "$X"

step "Choices"
ask WORK       "Set up work extras (azure, databricks, secrets)?" 0
ask HERDR      "Set up herdr (config, settings, skillshare panel)?" 1
ask SKILLSHARE "Set up skillshare (CLI + desktop app)?" 1
# Last, so the question can say exactly what would be installed.
PATH="$HOME/.local/bin:$PATH"   # where the herdr and skillshare installers put their binaries
TOINSTALL=""
for c in nu git gh starship zoxide uv just; do have "$c" || TOINSTALL="$TOINSTALL $c"; done
if [ "$WORK" = 1 ]; then for c in az databricks terraform; do have "$c" || TOINSTALL="$TOINSTALL $c"; done; fi
if [ "$HERDR" = 1 ]; then for c in herdr-app herdr-core; do have "$c" || TOINSTALL="$TOINSTALL $c"; done; fi
if [ "$SKILLSHARE" = 1 ]; then
    have skillshare || TOINSTALL="$TOINSTALL skillshare"
    [ "$PM" = brew ] && { brew list --cask skillshare-app >/dev/null 2>&1 || TOINSTALL="$TOINSTALL skillshare-app"; }
fi
if [ -n "$TOINSTALL" ]; then
    printf '  %sMissing, would be installed:%s%s\n' "$D" "$X" "$TOINSTALL"
    [ "$PM" = brew ] || { [ "$SKILLSHARE" != 1 ] || printf '  %s(Linux: the skillshare desktop app is a manual download)%s\n' "$D" "$X"; }
fi
ask INSTALL "Install the missing tools listed above?" 1
dflt() { case "$DEFAULTED" in *" $1"*) if [ "$YES" = 1 ]; then echo " (default)"; else echo " (default, no terminal)"; fi ;; esac; }
[ "$WORK" = 1 ] && ok "work" "yes$(dflt WORK)" || skip "work" "no, work modules will be unlinked$(dflt WORK)"
[ "$HERDR" = 1 ] && ok "herdr" "yes$(dflt HERDR)" || skip "herdr" "no$(dflt HERDR)"
[ "$SKILLSHARE" = 1 ] && ok "skillshare" "yes$(dflt SKILLSHARE)" || skip "skillshare" "no$(dflt SKILLSHARE)"
[ "$INSTALL" = 1 ] && ok "install" "yes$(dflt INSTALL)" || skip "install" "no, only reporting missing tools$(dflt INSTALL)"

# ---------------------------------------------------------------- dependencies
REQUIRED="nu git gh starship zoxide uv"
OPTIONAL="just"
WORK_DEPS="az databricks terraform"
HERDR_DEPS="herdr-app herdr-core"

install_brew() {
    if ! have brew; then
        run /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        eval "$(/opt/homebrew/bin/brew shellenv 2>/dev/null || /usr/local/bin/brew shellenv)"
    fi
    local pkgs=""
    have nu || pkgs="$pkgs nushell"
    for c in git gh starship zoxide uv just; do
        have "$c" || pkgs="$pkgs $c"
    done
    if [ "$WORK" = 1 ]; then
        have az || pkgs="$pkgs azure-cli"
        have databricks || pkgs="$pkgs databricks/tap/databricks"
        have terraform || pkgs="$pkgs hashicorp/tap/terraform"
    fi
    # shellcheck disable=SC2086
    if [ -n "$pkgs" ]; then run brew install $pkgs; fi
    return 0
}

install_apt() {
    local pkgs=""
    if ! have nu; then
        run bash -c "echo 'deb [trusted=yes] https://apt.fury.io/nushell/ /' | sudo tee /etc/apt/sources.list.d/fury.list >/dev/null"
        pkgs="$pkgs nushell"
    fi
    for c in git gh zoxide just; do
        have "$c" || pkgs="$pkgs $c"
    done
    # shellcheck disable=SC2086
    if [ -n "$pkgs" ]; then run sudo apt-get update && run sudo apt-get install -y $pkgs; fi
    if ! have starship; then run bash -c 'curl -sS https://starship.rs/install.sh | sh -s -- -y'; fi
    if ! have uv; then run bash -c 'curl -LsSf https://astral.sh/uv/install.sh | sh'; fi
    return 0
}

# skillshare: CLI via brew (macOS) or its install script (Linux, goes to ~/.local/bin).
# Desktop app: brew cask on macOS; on Linux it is a manual download.
install_skillshare() {
    if ! have skillshare; then
        if [ "$PM" = brew ]; then run brew install skillshare
        else run bash -c 'curl -fsSL https://raw.githubusercontent.com/runkids/skillshare/main/install.sh | sh'; fi
    fi
    if [ "$PM" = brew ]; then
        brew list --cask skillshare-app >/dev/null 2>&1 || { run brew tap runkids/tap && run brew install --cask skillshare-app; }
    else
        warn "skillshare-app" "Linux desktop app: download from https://github.com/runkids/skillshare-app/releases/latest"
    fi
}

# herdr: the official installer puts the app (and herdr-core if missing) under ~/.local/bin
# (Linux) or ~/Applications (macOS).
install_herdr() {
    if have herdr-app && have herdr-core; then return 0; fi
    run bash -c 'curl -fsSL https://releases.herdr.dev/app/install.sh | sh'
}

step "Dependencies"
if [ "$INSTALL" = 1 ]; then
    if [ "$PM" = brew ]; then install_brew; else install_apt; fi
    if [ "$HERDR" = 1 ]; then install_herdr; fi
    if [ "$SKILLSHARE" = 1 ]; then install_skillshare; fi
fi
MISSING=""
check_deps() { # kind(required|optional|work|herdr) cmds...
    local kind="$1" c; shift
    for c in "$@"; do
        if have "$c"; then
            ok "$c" "$(command -v "$c")"
        elif [ "$kind" = required ]; then
            bad "$c" "missing (required)"; MISSING="$MISSING $c"
        else
            warn "$c" "not installed ($kind)"
        fi
    done
}
# shellcheck disable=SC2086
{
    check_deps required $REQUIRED
    check_deps optional $OPTIONAL
    if [ "$WORK" = 1 ]; then check_deps work $WORK_DEPS; fi
    if [ "$SKILLSHARE" = 1 ]; then check_deps skillshare skillshare; fi
    if [ "$HERDR" = 1 ]; then check_deps herdr $HERDR_DEPS; fi
}
[ -z "$MISSING" ] || die "missing required:$MISSING (install them, or re-run and answer yes to install)"
sum_add "dependencies" "ok" "all required tools present"

# ---------------------------------------------------------------- nushell wiring
# Ask nushell where its dirs are, so XDG overrides and both OSes are handled.
AUTOLOAD="$(nu --no-config-file -c 'print $nu.user-autoload-dirs.0')"
VENDOR="$(nu --no-config-file -c 'print ($nu.data-dir | path join vendor autoload)')"
STARSHIP_TOML="$HOME/.config/starship.toml"
mkdir -p "$AUTOLOAD" "$VENDOR" "$(dirname "$STARSHIP_TOML")"

# Only our own symlinks are replaced; real files are never clobbered.
link() { # target dest
    local dst="$2"
    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        [ "$FORCE" = 1 ] || die "$dst exists and is not a symlink; move it aside or re-run with --force"
        rm -rf "$dst"; warn "force" "replaced existing $dst"
    fi
    ln -sfn "$1" "$dst"
}

step "Nushell modules"
# Drop links from an earlier run (e.g. without work) so toggling off really turns things off.
REMOVED=0
for l in "$AUTOLOAD"/*; do
    [ -L "$l" ] || continue
    case "$(readlink "$l")" in "$REPO"/nu/*) rm "$l"; REMOVED=$((REMOVED + 1)) ;; esac
done
[ "$REMOVED" = 0 ] || skip "cleanup" "removed $REMOVED old link(s) from earlier runs"

for f in core dev; do
    link "$REPO/nu/$f.nu" "$AUTOLOAD/$f.nu"
    ok "$f.nu" "linked"
done
if [ "$WORK" = 1 ]; then
    for f in "$REPO"/nu/work/*.nu; do
        n="$(basename "$f")"
        [ "$n" = secrets.template.nu ] && continue
        link "$f" "$AUTOLOAD/$n"
        ok "$n" "linked (work)"
    done
    if [ ! -e "$AUTOLOAD/secrets.nu" ]; then
        install -m 600 "$REPO/nu/work/secrets.template.nu" "$AUTOLOAD/secrets.nu"
        ok "secrets.nu" "created from template (chmod 600)"
        sum_add "secrets" "todo" "fill in $AUTOLOAD/secrets.nu"
    else
        skip "secrets.nu" "already exists, kept"
    fi
fi

step "Generated files"
# Machine-local values, read by the modules at load or call time. Generated, not committed.
cat > "$AUTOLOAD/00-local.nu" <<NU
# Generated by install.sh. Re-run install.sh to change.
\$env.CONFIG_REPO = "$REPO"
\$env.PROJECTS_DIR = "$PROJECTS"
NU
ok "00-local.nu" "CONFIG_REPO, PROJECTS_DIR"
# Tool init runs once here, not on every shell start.
zoxide init nushell > "$VENDOR/zoxide.nu" && ok "zoxide.nu" "vendor autoload"
starship init nu > "$VENDOR/starship.nu" && ok "starship.nu" "vendor autoload"
link "$REPO/starship/starship.toml" "$STARSHIP_TOML"
ok "starship.toml" "-> $STARSHIP_TOML"
sum_add "nushell" "ok" "core, dev$([ "$WORK" = 1 ] && echo ", work")"

# ---------------------------------------------------------------- herdr
# The main config is symlinked; core and app configs contain machine-specific absolute paths
# (nu, sounds), so they are rendered from templates. herdr-app rewrites its own settings.json,
# so an existing real file is never overwritten.
if [ "$HERDR" = 1 ]; then
    step "herdr"
    render() { # template dest
        local dst="$2"
        if [ -e "$dst" ] && [ ! -L "$dst" ] && [ "$FORCE" = 1 ]; then warn "force" "replacing existing $dst"
        elif [ -e "$dst" ] && [ ! -L "$dst" ]; then warn "$(basename "$(dirname "$dst")")" "kept existing $dst (--force to re-render)"; return; fi
        mkdir -p "$(dirname "$dst")"; rm -f "$dst"
        sed -e "s#@CONFIG_REPO@#$REPO#g" -e "s#@NU@#$(command -v nu)#g" "$1" > "$dst"
        ok "$(basename "$(dirname "$dst")")" "rendered $dst"
    }
    mkdir -p "$HOME/.config/herdr"
    link "$REPO/herdr/config.toml" "$HOME/.config/herdr/config.toml"
    ok "herdr" "linked ~/.config/herdr/config.toml"
    render "$REPO/herdr/core.template.toml" "$HOME/.config/herdr-core/config.toml"
    render "$REPO/herdr/app.template.json" "$HOME/.config/herdr-app/settings.json"
    # Skillshare panel: installed by skillshare's own plugin manager, which also keeps it updated.
    # With herdr-app open it clones the active layout as <name>-skillshare and switches to it;
    # otherwise only the files are installed (see the skillshare repo's herdr/README.md).
    if [ "$SKILLSHARE" != 1 ]; then
        skip "skillshare" "panel skipped (skillshare not selected)"
    elif have skillshare; then
        if skillshare plugin inspect skillshare -g >/dev/null 2>&1; then
            skip "skillshare" "panel already installed (skillshare plugin update skillshare -g)"
        elif run skillshare plugin add https://github.com/runkids/skillshare/tree/main/herdr/skillshare-mod --target herdr-app -g; then
            ok "skillshare" "panel installed"
        else
            warn "skillshare" "panel install failed; run the command above by hand"
        fi
    else
        warn "skillshare" "CLI not found, panel skipped (re-run with --install)"
    fi
    sum_add "herdr" "ok" "main linked, core/app rendered"
else
    sum_add "herdr" "skip" "not selected"
fi
[ "$SKILLSHARE" = 1 ] && sum_add "skillshare" "ok" "CLI$([ "$PM" = brew ] && echo " + app")$([ "$HERDR" = 1 ] && echo ", herdr panel")" || sum_add "skillshare" "skip" "not selected"
[ "$WORK" = 1 ] && sum_add "work" "ok" "env, azure, databricks" || sum_add "work" "skip" "not selected"

# ---------------------------------------------------------------- summary
printf '\n%s╭─ Summary ─────────────────────────────────%s\n' "$B$C" "$X"
for r in "${ROWS[@]}"; do
    IFS='|' read -r name state detail <<<"$r"
    case "$state" in
        ok) mark="$G✓$X" ;; todo) mark="$Y!$X" ;; *) mark="$D○$X" ;;
    esac
    printf '%s│%s %s %-13s %s%s%s\n' "$B$C" "$X" "$mark" "$name" "$D" "$detail" "$X"
done
printf '%s╰───────────────────────────────────────────%s\n' "$B$C" "$X"

printf '\n%sNext%s\n' "$B" "$X"
printf '  1. Remove any old %ssource ... _config.nu%s line from %s\n' "$B" "$X" "$(nu --no-config-file -c 'print $nu.config-path')"
printf '  2. Open a new shell\n'
[ "$WORK" != 1 ] || printf '  3. Fill in %s/secrets.nu (outside the repo)\n' "$AUTOLOAD"
printf '\n'
