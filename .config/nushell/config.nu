# config.nu: interactive settings, aliases and commands.
#
# See all options with:
#     config nu --doc | nu-highlight | less -R

#######################################
# Options
#######################################
$env.config.show_banner = false
$env.config.edit_mode = "vi"
# The Starship prompt looks strange with the built-in mode-dependent prompt
# additions. Rely on cursor shape instead.
$env.config.cursor_shape.vi_insert = "line"
$env.config.cursor_shape.vi_normal = "block"
$env.PROMPT_INDICATOR_VI_INSERT = ""
$env.PROMPT_INDICATOR_VI_NORMAL = ""

# Unit tests for many projects need more-generous soft limits on FDs.
ulimit --soft --file-descriptor-count 4096

#######################################
# History
#######################################
$env.config.history.file_format = "sqlite"
$env.config.history.max_size = 1_000_000
$env.config.history.isolation = false

#######################################
# Aliases and shortcuts
#######################################
alias :q = exit
def --wrapped :e [...args] { run-external $env.EDITOR ...$args }

def --wrapped vim [...args] { run-external $env.EDITOR ...$args }
def --wrapped vimdiff [...args] {
    if $env.EDITOR == "nvim" { ^nvim -d ...$args } else { ^vimdiff ...$args }
}

alias ll = ls --all --long
alias la = ls --all

# Make a dir and cd into it immediately
def --env take [dir: path] {
    mkdir $dir
    cd $dir
}

# Jump to project root
def --env r [] {
    let root = (do { ^git rev-parse --show-toplevel } | complete)
    if $root.exit_code == 0 { cd ($root.stdout | str trim) }
}

# Jump to a git project
def --env cc [dir: path = "."] {
    # tv only previews entries from its own source command, not from stdin. It
    # also draws its UI on stderr, so capture only stdout; `try` covers Esc.
    let source = $"fd --unrestricted --type d --max-depth 5 --exclude Library --exclude Applications '\\.git$' '($dir)' | sed -E 's#/\\.git/?$##'"
    let target = try {
        ^tv --source-command $source --preview-command 'eza -T -L 2 {}' | str trim
    } catch { "" }
    if ($target | is-not-empty) { cd $target }
}

# Rename files with wildcards, like zsh's `zmv -W`: mmv '*.txt' '*.md'.
# Supports `*`, `?` and `**/`; each wildcard in `to` takes the text matched by
# the corresponding wildcard in `from`.
def mmv [
    from: string    # source pattern, e.g. '*.txt' or '**/*_test.go'
    to: string      # destination with the same wildcards, e.g. '*.md'
    --dry-run (-n)  # print the renames without doing them
] {
    let wildcard = '\*\*/|\*|\?'
    let n_from = ($from | parse --regex $"\(($wildcard)\)" | length)
    let literals = ($to | split row --regex $wildcard)
    if ($literals | length) - 1 != $n_from {
        error make {msg: $"'($to)' must have the same wildcards as '($from)'"}
    }

    let pattern = (
        $from
        | str replace --all --regex '([.+^$(){}|\[\]\\])' '\$1'
        | str replace --all '**/' (char nul)
        | str replace --all '*' '([^/]*)'
        | str replace --all '?' '([^/])'
        | str replace --all (char nul) '((?:[^/]*/)*)'
    )
    let absolute = ($from | str starts-with "/")
    let renames = (
        glob $from
        | each {|p| if $absolute { $p } else { $p | path relative-to $env.PWD } }
        | sort
        | each {|src|
            let captures = ($src | parse --regex $"^($pattern)$" | first | values)
            let dst = (
                $literals
                | enumerate
                | each {|it| $it.item + ($captures | get --optional $it.index | default "") }
                | str join
            )
            {src: $src, dst: $dst}
        }
        | where src != dst
    )

    let dupes = ($renames | get dst | uniq --repeated)
    if ($dupes | is-not-empty) {
        error make {msg: $"multiple files would be renamed to: ($dupes | str join ', ')"}
    }
    let clobbered = ($renames | where { $in.dst | path exists } | get dst)
    if ($clobbered | is-not-empty) {
        error make {msg: $"refusing to overwrite: ($clobbered | str join ', ')"}
    }

    if $dry_run { return $renames }
    for r in $renames { mv $r.src $r.dst }
}
