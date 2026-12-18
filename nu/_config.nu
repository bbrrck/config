source zoxide.nu

# Print cwd on every directory change (zoxide jumps included)
$env.config.hooks.env_change.PWD = (
  $env.config.hooks.env_change.PWD | append {|_, after| print $"(ansi green)-> ($after)(ansi reset)"}
)

source azure.nu
source code-checks.nu
source databricks.nu
source env-vars-secret.nu
source env-vars.nu
source git.nu
source path.nu
source starship.nu

# Disable the default banner
$env.config.show_banner = false

#### Custom Aliases
source aliases.nu
