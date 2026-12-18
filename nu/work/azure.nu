# Separate Azure CLI profiles per shell session via AZURE_CONFIG_DIR.
# Regular account uses the default ~/.azure; admin account uses ~/.azure-admin.

# Switch current shell to the admin az profile (logs in if needed)
def --env az-admin [] {
    $env.AZURE_CONFIG_DIR = ($nu.home-dir | path join ".azure-admin")
    if (do { az account show } | complete).exit_code != 0 { az login }
}

# Switch current shell back to the regular az profile
def --env az-me [] {
    hide-env -i AZURE_CONFIG_DIR
}

# Split https://<account>.dfs.core.windows.net/<file_system>/<path> into parts
def adls-parse-url [url: string] {
    let u = ($url | url parse)
    let segs = ($u.path | str trim --char '/' | split row '/')
    {
        account: ($u.host | split row '.' | first)
        file_system: ($segs | first)
        path: ($segs | skip 1 | str join '/')
    }
}

# Recursively list ADLS Gen2 files, following pagination (az caps each call at 5000).
# Returns a table. With --out, also saves it (.csv or .json by extension).
def adls-ls [
    url: string          # https://<account>.dfs.core.windows.net/<file_system>/<path>
    --out (-o): path     # save results to this file
    --progress (-p)      # print per-page progress to stderr
] {
    let t = (adls-parse-url $url)
    let start = (date now)
    mut marker = null
    mut rows = []
    mut pages = 0
    loop {
        let m = if $marker == null { [] } else { [--marker $marker] }
        let res = (
            az storage fs file list --account-name $t.account --file-system $t.file_system
                --path $t.path --recursive true --num-results 5000 --show-next-marker ...$m
            | complete
        )
        if $res.exit_code != 0 { error make {msg: $"az failed:\n($res.stderr)"} }
        let page = ($res.stdout | from json)
        # last element is {nextMarker: <token|null>}; the rest are paths
        $rows = ($rows | append ($page | drop 1 | select name contentLength lastModified))
        $marker = ($page | last).nextMarker
        $pages += 1
        if $progress {
            let size = ($rows | get contentLength | each { default 0 } | math sum | into filesize)
            print -e $"page ($pages): ($rows | length) files, ($size), ((date now) - $start)"
        }
        if ($marker | is-empty) { break }
    }
    if $out != null { $rows | save -f $out }
    $rows
}

# Total size of an ADLS Gen2 folder, as a filesize.
def adls-du [
    url: string
    --progress (-p)  # print per-page progress to stderr
] {
    adls-ls $url --progress=$progress
    | get contentLength | each { default 0 } | math sum | into filesize
}
