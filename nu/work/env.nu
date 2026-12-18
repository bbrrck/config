# Work env vars and commands, loaded only by install.sh --work.
# Repos are found under $env.PROJECTS_DIR (set by install.sh --projects).

$env.ADM_USERNAME = 'adm-TISTANKO'
$env.DNA_METASTORE_DEV_MODE = 'TRUE'
$env.DNA_METASTORE_USE_QA_DATABASE = 'FALSE'
$env.DBX_ENV = 'dev'
$env.KEY_VAULT = 'dnacommonkeyvault01n1d02'
$env.UV_INDEX_DNA_PACKAGES_USERNAME = 'VssSessionToken'
$env.UV_KEYRING_PROVIDER = "subprocess"

# Zurich CA bundle, exported by certificates/README.md. Skipped if not generated.
let cert_bundle = ($env.CONFIG_REPO | path join certificates certs.pem)
if ($cert_bundle | path exists) {
    $env.SSL_CERT_FILE = $cert_bundle
    $env.REQUESTS_CA_BUNDLE = $cert_bundle
}

# Claude Code on the Zurich GPT-5.6 Sol profile
def --wrapped claude-sol [...args] {
    claude --settings ($nu.home-dir | path join ".claude" "sol-settings.json") ...$args
}
alias ccs = claude-sol

def admire [] {
    cd ($env.PROJECTS_DIR | path join zna-predictive-analytics dna-packages admire)
    uv run admire
}

alias adm = admire

def par [] {
    cd ($env.PROJECTS_DIR | path join zna-predictive-analytics dna-packages admire)
    uv run par
}
