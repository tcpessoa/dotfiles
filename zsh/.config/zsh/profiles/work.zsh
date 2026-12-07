# Work machines. Sourced by .zshrc when DOTFILES_PROFILE=work.

# Claude Code: the work account is the default (~/.claude). Personal folders use
# the personal account (~/.claude-personal), the same split git makes with its
# includeIf on ~/work. setup/claude builds both folders.
#   cme   personal account from anywhere (random questions)
#   cw    work account from anywhere, even in a personal folder
claude_personal_paths=("$HOME/code" "${DOTFILES_DIR:-$HOME/dotfiles}")

claude() {
  local p
  if [[ -z "$CLAUDE_CONFIG_DIR" ]]; then
    for p in $claude_personal_paths; do
      if [[ "$PWD/" == "$p/"* ]]; then
        CLAUDE_CONFIG_DIR="$HOME/.claude-personal" command claude "$@"
        return
      fi
    done
  fi
  command claude "$@"
}
cme() { CLAUDE_CONFIG_DIR="$HOME/.claude-personal" command claude "$@"; }
cw()  { CLAUDE_CONFIG_DIR="$HOME/.claude" command claude "$@"; }
