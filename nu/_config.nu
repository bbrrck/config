source zoxide.nu

# Print cwd on every directory change (zoxide jumps included)
$env.config.hooks.env_change.PWD = (
  $env.config.hooks.env_change.PWD | append {|_, after| print $"(ansi green)-> ($after)(ansi reset)"}
)

#### Custom Aliases
source aliases.nu

#### Custom Databricks Helper Commands 
source databricks.nu

#### Azure CLI profile switching (regular/admin)
source azure.nu

#### Environment Variables
source env-vars-secret.nu
source env-vars.nu

#### Path
source path.nu

#### Prompt
# source oh-my-posh.nu
source starship.nu

#### Git
source git.nu

# Disable the default banner
$env.config.show_banner = false