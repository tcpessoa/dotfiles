# dotfiles

Configs linked into `$HOME` with stow, packages from layered Brewfiles, and a
machine file that says which machine this is and whether it's a work or a
personal one.

## Provision a machine

Bare machine (no git, no brew, no SSH key):

```sh
curl -fsSL https://raw.githubusercontent.com/tcpessoa/dotfiles/main/setup/init | bash
```

Repo already cloned:

```sh
./install            # everything; safe to re-run
./install --dry-run  # print what it would change, change nothing
```

The first run asks three things and saves the answers to
`~/.config/dotfiles/machine`: the machine name (pre-filled with the hostname),
the profile (`work` or `personal`), and whether to install GUI apps. After that
it never asks again, and renaming the host changes nothing. To answer up front:
`DOTFILES_MACHINE=axiom DOTFILES_PROFILE=personal ./install`.

| Step | What it does |
|---|---|
| `setup/bootstrap` | Xcode CLT + Homebrew, the machine file, local files, zsh plugins, TPM, nvim submodule |
| `packages/install` | rustup, nvm + node LTS, then the Brewfile layers |
| `setup/sync-stow` | links every config file into `$HOME` |
| `setup/claude` | builds the Claude Code config folders for the profile |
| `setup/postinstall` | `gh auth login`, HTTPS→SSH remote, tmux and nvim plugins |

Each step runs on its own too, and each takes `--dry-run` and `--yes`.

## Day to day: `dot`

```sh
dot doctor      # is this machine in sync with the repo? changes nothing
dot diff        # the details: packages missing or unlisted, links, Claude config, repo
dot update      # git pull, then ./install    (dot update -n to preview)
dot upgrade     # newer brew, rust, uv, npm, tmux and nvim plugin versions (-n to preview)
cd "$(dot cd)"  # jump to the repo
```

Editing an already-linked config is live on save. A new file needs
`./setup/sync-stow` (or `dot update`); a package change needs
`./packages/install`. Nothing upgrades on its own: `dot doctor` shows how many
brew packages are outdated and when `dot upgrade` last ran.

## Machines and profiles

```
~/.config/dotfiles/        this machine only, never in git
  machine                  DOTFILES_MACHINE, DOTFILES_PROFILE, DOTFILES_GUI, DOTFILES_DIR
  env.local                secrets and toggles (mode 600); safe to copy between machines
  gitconfig-work           work git identity, used for repos under ~/work/ (work machines)
  local.zsh                optional: shell config for this machine only
```

The profile picks one layer of each:

| | every machine | profile layer | machine layer |
|---|---|---|---|
| packages | `packages/Brewfile` | `packages/profiles/<profile>.Brewfile` | `packages/machines/<name>.Brewfile` |
| zsh | `zsh/.config/zsh/*` | `zsh/.config/zsh/profiles/<profile>.zsh` | `~/.config/dotfiles/local.zsh` |
| Claude | `claude/settings/base.json` | `claude/settings/personal.json` (personal folder only) | |

A work machine still keeps personal things apart by folder. Repos in `~/work/`
use the work git identity, and everything else uses the personal one.

Machines: `axiom` (personal MacBook Air), `blazar` (work MacBook Pro).

## Packages

Brewfiles (`brew bundle`). Casks are skipped on machines with
`DOTFILES_GUI=0`. To find what's installed but not listed, or listed but not
installed, run `dot diff`.

## Claude Code

`setup/claude` builds the config folders for the profile:

- **Personal machine:** `~/.claude`.
- **Work machine:** `~/.claude` for work (the default) and `~/.claude-personal` for personal. Running `claude` in `~/code` or in this repo picks the personal one, like git does by folder. `cme` forces personal from anywhere, and `cw` forces work.

In each folder, `CLAUDE.md` and each skill are links into `claude/`.
`settings.json` is a real file. It is merged from what Claude wrote, then
`base.json`, then the profile layer; keys in the layers win. The work folder has
no layer: its work-only keys (`model`, `autoMode`, which names the employer's
org) live in `~/.claude/settings.json` itself and are never overwritten.

## Neovim

A submodule of my [kickstart.nvim fork](https://github.com/tcpessoa/kickstart.nvim),
cloned over HTTPS and linked whole to `~/.config/nvim`. The fork ignores
`lazy-lock.json`, so plugin versions aren't pinned in git: a new machine gets
the latest of each, and `dot upgrade` updates them and rewrites that machine's
own lock file.
