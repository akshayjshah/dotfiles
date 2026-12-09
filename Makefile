# See https://tech.davis-hansson.com/p/make/
SHELL := bash
.DELETE_ON_ERROR:
.SHELLFLAGS := -eu -o pipefail -c
.DEFAULT_GOAL := help
MAKEFLAGS += --warn-undefined-variables
MAKEFLAGS += --no-builtin-rules
MAKEFLAGS += --no-print-directory

# Apple's make is too old for .SHELLFLAGS. Bootstrap with it but use gmake afterwards.
ifeq ($(filter undefine,$(.FEATURES)),)
$(warning GNU Make $(MAKE_VERSION) ignores .SHELLFLAGS; use gmake once Homebrew is installed)
endif

export GOPATH := $(HOME)
# Bootstrap with Homebrew's Go, but this controls the toolchain afterwards. Bump by hand.
export GOTOOLCHAIN := go1.27.5+auto
export HOMEBREW_BUNDLE_FILE := $(HOME)/Brewfile
export PATH := /opt/homebrew/bin:$(HOME)/.cargo/bin:$(PATH)

BREW := /opt/homebrew/bin/brew
RUSTUP := $(HOME)/.cargo/bin/rustup
NU_DEFAULT_DIR := $(HOME)/Library/Application Support/nushell
NU_AUTOLOAD_DIR := $(HOME)/.config/nushell/autoload

.PHONY: help
help:
	@grep -E '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*## "}; {printf "%-12s %s\n", $$1, $$2}'

.PHONY: setup
setup: sys-pkg rust-pkg go-pkg nvim-pkg nu-cfg ## Set up a development environment
	@gh auth status &>/dev/null || echo 'Run `gh auth login` to set up the GitHub CLI'
	@# Rex: Settings > Terminal > Typography, set Cascadia Code 16
	@# Rex: Settings > Terminal, set shell to /opt/homebrew/bin/nu
	@# Rex: Settings > Themes > Import Theme, get Nord and Nord Light from Ghostty
	@# Chrome: https://chromewebstore.google.com/detail/nord/abehfkkfjlplnjadfcjiflnejblfmmpj?hl=en

.PHONY: update
update: $(BREW) ## Update all managed packages and tools
	@# Ordering matters (brew before toolchains), so recurse instead of
	@# expressing this as prerequisites.
	$(BREW) update --quiet
	$(BREW) upgrade --quiet
	$(MAKE) go-pkg rust-pkg nu-cfg
	@# Apply plugin updates w/o review and rewrite nvim-pack-lock.json.
	nvim --headless -c 'lua vim.pack.update(nil, { force = true })' +qa
	@# Fail the target if the nvim-treesitter install fails.
	nvim --headless -c "lua if not require('nvim-treesitter').update():wait(300000) then vim.cmd.cquit() end" +qa
	gh extension upgrade --all

.PHONY: clean
clean: $(BREW) ## Partially clean up installed resources
	@# List packages missing from the Brewfile; add --force to remove.
	$(BREW) bundle cleanup
	$(BREW) autoremove
	$(BREW) cleanup
	@# Delete plugins that init.lua no longer loads.
	nvim --headless -c 'lua vim.pack.del(vim.iter(vim.pack.get()):filter(function(p) return not p.active end):map(function(p) return p.spec.name end):totable())' +qa

.PHONY: sys-pkg
sys-pkg: $(BREW)
	$(BREW) trust --quiet --formula withered-magic/brew/starpls
	$(BREW) bundle install --quiet

.PHONY: rust-pkg
rust-pkg: sys-pkg $(RUSTUP)
	$(RUSTUP) -q default stable
	$(RUSTUP) -q update
	$(RUSTUP) -q component add rust-analyzer rust-src

.PHONY: go-pkg
go-pkg: sys-pkg
	@# Persist Go config so every shell and editor sees it.
	go env -w GOTOOLCHAIN=$(GOTOOLCHAIN)
	go env -w GOPATH=$(GOPATH)
	go telemetry on
	@# The auto-downloaded toolchain's gofmt isn't on PATH, so build our own.
	go build -o $(GOPATH)/bin/gofmt cmd/gofmt
	@# From Go project. Multi-package installs must share a module.
	go install golang.org/x/perf/cmd/benchstat@latest
	go install golang.org/x/review/git-codereview@latest
	go install \
		golang.org/x/tools/cmd/goimports@latest \
		golang.org/x/tools/cmd/stringer@latest
	go install golang.org/x/tools/gopls@latest
	go install golang.org/x/vuln/cmd/govulncheck@latest
	@# Third-party. Prefer Homebrew unless tools are tied to Go toolchain.
	go install github.com/orlangure/gocovsh@latest

.PHONY: nu-cfg
nu-cfg: sys-pkg
	@# On MacOS, convert Nu's default config dir (~/Library/Application Support/nushell)
	@# into a symlink.
	@if [ -L "$(NU_DEFAULT_DIR)" ]; then \
		ln -sfn "$(HOME)/.config/nushell" "$(NU_DEFAULT_DIR)"; \
	elif [ -e "$(NU_DEFAULT_DIR)" ]; then \
		echo "Move $(NU_DEFAULT_DIR) aside, then rerun make nu-cfg" >&2; exit 1; \
	else \
		mkdir -p "$$(dirname "$(NU_DEFAULT_DIR)")" && ln -s "$(HOME)/.config/nushell" "$(NU_DEFAULT_DIR)"; \
	fi
	mkdir -p "$(NU_AUTOLOAD_DIR)"
	starship init nu > "$(NU_AUTOLOAD_DIR)/starship.nu"
	tv init nu > "$(NU_AUTOLOAD_DIR)/television.nu"

.PHONY: nvim-pkg
nvim-pkg: sys-pkg
	@# Starting Neovim installs missing plugins at the revisions in
	@# nvim-pack-lock.json; then wait for the Tree-sitter parsers to build.
	nvim --headless -c "lua if not require('nvim-treesitter').install(vim.g.ts_parsers):wait(300000) then vim.cmd.cquit() end" +qa

$(BREW):
	/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

$(RUSTUP):
	curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path
