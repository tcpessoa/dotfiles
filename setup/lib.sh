# Shared helpers for the provisioning scripts (install, setup/*, packages/*, dot).
# Source this; don't execute it. Keep it bash 3.2 clean: that is /bin/bash on a
# stock macOS, and it runs before Homebrew exists.
#
# Three ideas live here, so every script agrees on them:
#   - the machine file: which machine this is and what profile it carries
#   - the local dir: machine-only files (secrets, work identity) outside the repo
#   - dry run: every change goes through run/put_file/move_path, which only print

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------

# Same XDG dirs as init.zsh, so scripts and the interactive shell agree on where
# tools keep state. Homebrew, for one, keeps its tap trust list in
# $XDG_CONFIG_HOME/homebrew when that is set and in ~/.homebrew when it isn't.
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

# Repo root, derived from this library's own location: nothing is tied to ~/dotfiles.
dotfiles_root() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd
}

# Machine-only files live here, never in the repo: a stray `git add -f` can't
# publish them, and copying env.local between machines can't carry the wrong
# machine name with it.
DOTFILES_LOCAL_DIR="$XDG_CONFIG_HOME/dotfiles"
DOTFILES_MACHINE_FILE="$DOTFILES_LOCAL_DIR/machine"
DOTFILES_ENV_FILE="$DOTFILES_LOCAL_DIR/env.local"

# ---------------------------------------------------------------------------
# Identity
# ---------------------------------------------------------------------------

dotfiles_os() {
  case "$OSTYPE" in
    darwin*) echo macos ;;
    linux*)  echo linux ;;
    *)       echo unknown ;;
  esac
}

# The OS's own short host name. Only a default for the machine name: macOS
# renames hosts by itself on a network clash (Foo -> Foo-2), so nothing keys on it.
dotfiles_hostname() {
  scutil --get LocalHostName 2>/dev/null || hostname -s
}

# Set every macOS host name field at once. Needs sudo. Cosmetic only.
dotfiles_set_hostname() {
  local new="$1"
  run sudo scutil --set ComputerName "$new"
  run sudo scutil --set LocalHostName "$new"
  run sudo scutil --set HostName "$new.local"
}

# Load the machine file into DOTFILES_MACHINE / DOTFILES_PROFILE / DOTFILES_GUI.
# Values already in the environment win, so `DOTFILES_MACHINE=x ./install` can
# answer the onboarding questions up front (CI, scripted setups).
# Without a file, falls back to defaults: hostname, the legacy WORK_ENV flag, GUI on.
dotfiles_load_machine() {
  local m="${DOTFILES_MACHINE:-}" p="${DOTFILES_PROFILE:-}" g="${DOTFILES_GUI:-}"
  # shellcheck disable=SC1090
  [[ -r "$DOTFILES_MACHINE_FILE" ]] && source "$DOTFILES_MACHINE_FILE"
  [[ -n "$m" ]] && DOTFILES_MACHINE="$m"
  [[ -n "$p" ]] && DOTFILES_PROFILE="$p"
  [[ -n "$g" ]] && DOTFILES_GUI="$g"
  : "${DOTFILES_MACHINE:=$(dotfiles_hostname)}"
  if [[ -z "${DOTFILES_PROFILE:-}" ]]; then
    if [[ "${WORK_ENV:-}" == "true" ]]; then DOTFILES_PROFILE=work; else DOTFILES_PROFILE=personal; fi
  fi
  : "${DOTFILES_GUI:=1}"
  export DOTFILES_MACHINE DOTFILES_PROFILE DOTFILES_GUI
}

dotfiles_has_machine_file() { [[ -r "$DOTFILES_MACHINE_FILE" ]]; }

# Load the machine-local env (API keys, toggles). The legacy in-repo location is
# still read until setup/migrate moves it out.
dotfiles_load_env() {
  local f
  for f in "$DOTFILES_ENV_FILE" "$(dotfiles_root)/zsh/.config/zsh/env.local"; do
    # shellcheck disable=SC1090
    [[ -r "$f" ]] && { source "$f"; break; }
  done
  return 0
}

# Package layers for this machine, most general first. Missing files are skipped,
# so a machine with nothing special needs no file of its own.
dotfiles_brewfiles() {
  local root f
  root="$(dotfiles_root)/packages"
  for f in "$root/Brewfile" \
           "$root/profiles/$DOTFILES_PROFILE.Brewfile" \
           "$root/machines/$DOTFILES_MACHINE.Brewfile"; do
    [[ -f "$f" ]] && echo "$f"
  done
  return 0
}

# All layers as one Brewfile, so `brew bundle check/cleanup` see the union.
# With DOTFILES_GUI=0, casks (GUI apps and fonts) are left out.
dotfiles_combined_brewfile() {
  local out="$1" f
  : > "$out"
  while IFS= read -r f; do
    printf '# --- %s\n' "${f#"$(dotfiles_root)/"}" >> "$out"
    if [[ "$DOTFILES_GUI" == "0" ]]; then
      grep -vE '^[[:space:]]*cask[[:space:]]' "$f" >> "$out" || true
    else
      cat "$f" >> "$out"
    fi
  done < <(dotfiles_brewfiles)
}

# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------
# Everything goes to stderr so `ask` can return its answer on stdout.

say()  { printf '\033[1;34m==>\033[0m %s\n' "$*" >&2; }
warn() { printf '\033[1;33m ! \033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m x \033[0m %s\n' "$*" >&2; exit 1; }
ok()   { printf '\033[1;32m ✓ \033[0m %s\n' "$*" >&2; }

# ---------------------------------------------------------------------------
# Arguments and dry run
# ---------------------------------------------------------------------------
# Every entrypoint calls `dotfiles_args "$@"`. The flags are exported, so a
# parent's --dry-run reaches every child script without re-passing it.
#
#   -n, --dry-run   print what would change, change nothing (implies --yes)
#   -y, --yes       take the default for every prompt

dotfiles_args() {
  local a
  for a in "$@"; do
    case "$a" in
      -n|--dry-run) export DOTFILES_DRY_RUN=1 DOTFILES_YES=1 ;;
      -y|--yes)     export DOTFILES_YES=1 ;;
      -h|--help)    dotfiles_usage; exit 0 ;;
      *)            die "Unknown argument: $a (try --help)" ;;
    esac
  done
  # Announce once, not once per child script.
  if dry && [[ -z "${DOTFILES_DRY_ANNOUNCED:-}" ]]; then
    say "Dry run: nothing will be changed."
    export DOTFILES_DRY_ANNOUNCED=1
  fi
  return 0
}

# Prints the calling script's header comment as its help text.
dotfiles_usage() {
  sed -n '2,/^[^#]/{/^#/s/^# \{0,1\}//p;}' "$0"
  printf '\nOptions:\n  -n, --dry-run  print what would change, change nothing\n  -y, --yes      take the default for every prompt\n'
}

dry() { [[ "${DOTFILES_DRY_RUN:-}" == "1" ]]; }

# Print a planned change in dry run.
would() { printf '\033[2m   would:\033[0m %s\n' "$*" >&2; }

# Run a command, or only print it in dry run.
run() {
  if dry; then would "$(printf '%q ' "$@")"; return 0; fi
  "$@"
}

# Run a shell snippet (pipes, redirects), or only print it in dry run.
run_sh() {
  if dry; then would "$1"; return 0; fi
  bash -c "$1"
}

# put_file <path> [mode] — write stdin to path (creating parents).
put_file() {
  local dest="$1" mode="${2:-}"
  if dry; then cat >/dev/null; would "write $dest${mode:+ (mode $mode)}"; return 0; fi
  mkdir -p "$(dirname "$dest")"
  cat > "$dest"
  [[ -n "$mode" ]] && chmod "$mode" "$dest"
  return 0
}

# move_path <src> <dest> — mv, creating dest's parent; refuses to overwrite.
move_path() {
  local src="$1" dest="$2"
  [[ -e "$dest" || -L "$dest" ]] && { warn "Not moving $src: $dest already exists."; return 1; }
  if dry; then would "move $src -> $dest"; return 0; fi
  mkdir -p "$(dirname "$dest")"
  mv "$src" "$dest"
}

# ---------------------------------------------------------------------------
# Prompts
# ---------------------------------------------------------------------------
# Prompts read from /dev/tty, never stdin: the `curl … | bash` entrypoint has the
# script itself on stdin. With --yes, --dry-run, or no tty, every prompt silently
# takes its default.

dotfiles_interactive() {
  [[ "${DOTFILES_YES:-}" == "1" ]] && return 1
  [[ -r /dev/tty && -w /dev/tty ]]
}

# ask <prompt> [default] -> answer on stdout
ask() {
  local prompt="$1" default="${2:-}" reply
  if ! dotfiles_interactive; then
    echo "$default"
    return 0
  fi
  printf '\033[1;36m ? \033[0m %s [\033[1m%s\033[0m]: ' "$prompt" "$default" >/dev/tty
  IFS= read -r reply </dev/tty || reply=""
  echo "${reply:-$default}"
}

# ask_yn <prompt> [y|n] -> exit status 0 for yes
ask_yn() {
  local prompt="$1" default="${2:-y}" reply
  if ! dotfiles_interactive; then
    [[ "$default" == "y" ]]
    return
  fi
  while true; do
    if [[ "$default" == "y" ]]; then
      printf '\033[1;36m ? \033[0m %s [\033[1mY\033[0m/n]: ' "$prompt" >/dev/tty
    else
      printf '\033[1;36m ? \033[0m %s [y/\033[1mN\033[0m]: ' "$prompt" >/dev/tty
    fi
    IFS= read -r reply </dev/tty || reply=""
    reply="${reply:-$default}"
    case "$reply" in
      y|Y|yes|YES|Yes) return 0 ;;
      n|N|no|NO|No)    return 1 ;;
      *)               warn "Answer y or n." ;;
    esac
  done
}

# Keep sudo warm so password prompts happen once, up front, instead of
# interrupting a long unattended run. Skipped in dry run: nothing needs it.
dotfiles_sudo_keepalive() {
  dry && return 0
  dotfiles_interactive || return 0
  sudo -v </dev/tty || die "sudo is required to provision this machine."
  # `|| true`: the subshell inherits errexit, so a single transient sudo failure
  # would otherwise kill the keepalive for the rest of the run and the next step
  # would prompt for a password again.
  ( while true; do sudo -n true || true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
}

# Put Homebrew on PATH for the *current* process. The Homebrew installer only
# prints this line; it does not run it. Without this, every step after the brew
# install in a single `./install` run has no `brew` on PATH.
dotfiles_brew_shellenv() {
  command -v brew >/dev/null 2>&1 && return 0
  local prefix
  for prefix in /opt/homebrew /usr/local /home/linuxbrew/.linuxbrew; do
    if [[ -x "$prefix/bin/brew" ]]; then
      eval "$("$prefix/bin/brew" shellenv)"
      return 0
    fi
  done
  return 1
}
