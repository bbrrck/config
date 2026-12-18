# Core shell setup, always loaded: PATH, banner, helpers, reload.
# CONFIG_REPO and PROJECTS_DIR come from autoload/00-local.nu (written by install.sh).

$env.config.show_banner = false
$env.USERNAME = (whoami)

# PATH: prepend per-OS dirs that exist.
use std/util "path add"
let path_dirs = match $nu.os-info.name {
    "macos" => ["/opt/homebrew/bin" ($nu.home-dir | path join ".local" "bin")]
    _ => [($nu.home-dir | path join ".local" "bin")]
}
path add ($path_dirs | where {|p| $p | path exists })

#### Helpers
alias ? = echo "?a=aliases, ?c=commands, ?e=$env, ?s=engine-stats, ?x=externs, ?m=modules, ?v=variables"
alias ?a = scope aliases
alias ?c = scope commands
alias ?e = echo $env
alias ?s = scope engine-stats
alias ?x = scope externs
alias ?m = scope modules
alias ?v = scope variables

## Print config paths
alias nuc = echo $nu.config-path
alias nue = echo $nu.env-path

def reload [] {
    exec nu
}

# Load the VIA layout onto the Megalodon macro pad (see keyboard_mappings/via/README.md)
def --wrapped via-load [...args] {
    uv run ($env.CONFIG_REPO | path join keyboard_mappings via via_load.py) ...$args
}
