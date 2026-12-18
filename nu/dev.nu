# Dev tooling, always loaded: git worktrees, git/python aliases, codechecks.

# Git Worktree shortcuts

def "gw ls" [] {
    let cwd = $env.PWD
    ^git worktree list --porcelain
    | split row "\n\n"
    | where {|r| $r | str trim | is-not-empty }
    | each {|r|
        let f = $r | lines | parse "{key} {value}" | transpose -r -d
        let p = $f.worktree
        {
            path: (if $p == $cwd { "." } else if ($p | str starts-with $"($cwd)/") { $p | path relative-to $cwd } else { $p })
            head: ($f.HEAD | str substring 0..7)
            branch: ($f.branch? | default "(detached)" | str replace "refs/heads/" "")
        }
    }
}

def --env "gw add" [branch: string, from: string = "main"] {
    let path = $branch
    print $"Adding worktree for existing branch '($branch)' at path '($path)'"
    git worktree add -b $branch $branch $from
    cd $path
    git status
}

def "gw rm" [branch: string, --force] {
    print $"Removing worktree for branch '($branch)' [force: ($force)]"
    git worktree remove $branch --force
    print $"Removing branch '($branch)'"
    if $force {
        git branch -D $branch
    } else {
        git branch -d $branch
    }
}

def gw [] {
    help gw
}

alias gwl = gw ls
alias gwa = gw add
alias gwr = gw rm

# Return first capture group `n` of `pattern` in `text` as int (0 if no match).
def match-count [text: string, pattern: string]: nothing -> int {
    let m = ($text | parse --regex $pattern)
    if ($m | is-empty) { 0 } else { $m.0.n | into int }
}

def status-cell [ok: bool]: nothing -> string {
    if $ok { $"(ansi green_bold)✓(ansi reset)" } else { $"(ansi red_bold)✗(ansi reset)" }
}

# Number of python files ruff would check.
def ruff-file-count []: nothing -> int {
    ^uv run --locked ruff check --show-files | complete | get stdout | lines | where {|l| $l | str ends-with ".py" } | length
}

def codechecks [] {
    print $"(ansi green_bold)🚀 Running Code Checks(ansi reset)\n"
    let start = (date now)
    mut rows = []
    mut failed = false

    # Sync env (abort on failure: later checks are meaningless without it)
    print $"(ansi blue_bold)▶ uv sync(ansi reset)"
    let sync = (^uv sync | complete)
    print ($sync.stdout + $sync.stderr | str trim)
    if $sync.exit_code != 0 {
        print $"\n(ansi red_bold)✗ uv sync failed(ansi reset)"
        return
    }

    # Ruff format
    print $"\n(ansi blue_bold)▶ Ruff Format(ansi reset)"
    let fmt = (^uv run --locked ruff format | complete)
    print ($fmt.stdout + $fmt.stderr | str trim)
    let reformatted = (match-count $fmt.stdout '(?P<n>\d+) files? reformatted')
    let unchanged = (match-count $fmt.stdout '(?P<n>\d+) files? left unchanged')
    $rows = ($rows | append {
        check: "ruff format"
        files: ($reformatted + $unchanged)
        result: $"($reformatted) reformatted"
        suppressed: "-"
        status: (status-cell ($fmt.exit_code == 0))
    })
    if $fmt.exit_code != 0 { $failed = true }

    # Ruff check
    print $"\n(ansi blue_bold)▶ Ruff Check(ansi reset)"
    let lint = (^uv run --locked ruff check --fix --output-format json | complete)
    let lint_errors = (try { $lint.stdout | from json | length } catch { 0 })
    let lint_all = (^uv run --locked ruff check --no-fix --ignore-noqa --output-format json | complete)
    let lint_unfiltered = (try { $lint_all.stdout | from json | length } catch { $lint_errors })
    let lint_suppressed = ([($lint_unfiltered - $lint_errors) 0] | math max)
    if $lint.exit_code != 0 {
        ^uv run --locked ruff check --no-fix --output-format concise | complete | get stdout | print
    }
    print $"  ($lint_errors) errors, ($lint_suppressed) suppressed"
    $rows = ($rows | append {
        check: "ruff check"
        files: (ruff-file-count)
        result: $"($lint_errors) errors"
        suppressed: $lint_suppressed
        status: (status-cell ($lint.exit_code == 0))
    })
    if $lint.exit_code != 0 { $failed = true }

    # Pyrefly
    print $"\n(ansi blue_bold)▶ Pyrefly(ansi reset)"
    let py = (^uv run --locked pyrefly check --summary --output-format json | complete)
    let py_errors = (try { $py.stdout | from json | get errors | length } catch { 0 })
    let py_suppressed = (match-count $py.stderr '\((?P<n>\d+) suppressed\)')
    let py_modules = (match-count $py.stderr '(?P<n>\d+) modules?')
    if $py.exit_code != 0 { print ($py.stdout + $py.stderr | str trim) }
    print $"  ($py_errors) errors, ($py_suppressed) suppressed"
    $rows = ($rows | append {
        check: "pyrefly"
        files: $py_modules
        result: $"($py_errors) errors"
        suppressed: $py_suppressed
        status: (status-cell ($py.exit_code == 0))
    })
    if $py.exit_code != 0 { $failed = true }

    # Pytest
    print $"\n(ansi blue_bold)▶ Pytest(ansi reset)"
    let pt = (^uv run --locked pytest -q | complete)
    print ($pt.stdout + $pt.stderr | str trim)
    let passed = (match-count $pt.stdout '(?P<n>\d+) passed')
    let failures = (match-count $pt.stdout '(?P<n>\d+) failed') + (match-count $pt.stdout '(?P<n>\d+) errors?')
    $rows = ($rows | append {
        check: "pytest"
        files: ($passed + $failures)
        result: $"($failures) failures"
        suppressed: (match-count $pt.stdout '(?P<n>\d+) skipped')
        status: (status-cell ($pt.exit_code == 0))
    })
    if $pt.exit_code != 0 { $failed = true }

    let elapsed = ((date now) - $start | format duration sec)
    print $"\n(ansi green_bold)Summary(ansi reset) \(files = files/modules, tests for pytest; suppressed = noqa/ignore, skipped for pytest\)"
    print ($rows | rename check "files/tests" result suppressed status | table)
    if $failed {
        print $"(ansi red_bold)✗ Some checks failed(ansi reset) in ($elapsed)"
    } else {
        print $"(ansi green_bold)✅ All checks passed(ansi reset) in ($elapsed)"
    }
}

## Git shortcuts
alias ga = git add
alias gb = git branch --all
alias gc = git commit
alias gf = git pull
alias gm = git merge
alias gp = git push
alias gx = git checkout

## Python virtualenv
alias venv = overlay use .venv/bin/activate.nu
alias d = deactivate

## Common commands
alias rf = uv run ruff format
alias rc = uv run ruff check
alias pf = uv run pyrefly check
alias tc = uv run ty check
alias pts = uv run pytest
alias tf = terraform
alias ch = codechecks
alias cc = claude
alias j = just
