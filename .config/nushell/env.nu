# env.nu: environment variables and PATH. Loaded before config.nu.

#######################################
# XDG Base Dirs
#######################################
$env.XDG_CONFIG_HOME = ($env.HOME | path join .config)
$env.XDG_CACHE_HOME = ($env.HOME | path join .cache)
$env.XDG_DATA_HOME = ($env.HOME | path join .local share)
$env.XDG_STATE_HOME = ($env.HOME | path join .local state)

#######################################
# Languages and Terminfo
#######################################
$env.LANG = "en_US.UTF-8"
$env.LC_ALL = "en_US.UTF-8"

#######################################
# Path additions
#######################################
# Rex and Ghostty don't run nu as a login shell, so nothing has run macOS's
# path_helper. Pick up /etc/paths and /etc/paths.d (which is how Homebrew
# registers itself) first.
let system_paths = (
    ["/etc/paths"] ++ (glob /etc/paths.d/*)
    | where { path exists }
    | each { open --raw $in | lines | str trim | where { is-not-empty } }
    | flatten
)
$env.PATH = ($env.PATH | split row (char esep) | append $system_paths | uniq)

let brew_prefix = if ("/opt/homebrew" | path exists) {
    "/opt/homebrew"
} else if (which brew | is-not-empty) {
    ^brew --prefix | str trim
} else {
    $env.HOME
}

# Each entry is prepended, so the last one added wins (same order as .zshrc).
let additions = [
    "/usr/local/sbin"
    ($brew_prefix | path join opt coreutils libexec gnubin)
    "/opt/homebrew/bin"
    "/opt/homebrew/sbin"
    "/opt/homebrew/opt/make/libexec/gnubin"
    "/opt/homebrew/opt/curl/bin"
    ($env.HOME | path join .cargo bin)
    ($env.HOME | path join .local bin)
    ($env.HOME | path join bin)
]
$env.PATH = (
    $additions
    | where { path exists }
    | reduce --fold $env.PATH {|dir, acc| $acc | prepend $dir }
    | uniq
)

#######################################
# vi everywhere
#######################################
$env.EDITOR = if (which nvim | is-not-empty) { "nvim" } else { "vim" }

#######################################
# Go
#######################################
# GOTOOLCHAIN, GOPATH, and GOTELEMETRY are set with `go env -w` from the
# Makefile.

#######################################
# Fuzzy finding
#######################################
if (which fd | is-not-empty) {
    $env.FZF_DEFAULT_COMMAND = "fd --hidden --type f --follow --exclude .git"
}
