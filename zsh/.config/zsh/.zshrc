# zmodload zsh/zprof
source $HOME/.config/zsh/init.zsh

source $HOME/.config/zsh/settings.zsh
source $HOME/.config/zsh/aliases.zsh
source $HOME/.config/zsh/functions.zsh
source $HOME/.config/zsh/completions.zsh

# Profile layer (tracked: zsh/.config/zsh/profiles/<work|personal>.zsh), then
# this machine's own additions (untracked: ~/.config/dotfiles/local.zsh).
[[ -r "$ZDOTDIR/profiles/$DOTFILES_PROFILE.zsh" ]] && source "$ZDOTDIR/profiles/$DOTFILES_PROFILE.zsh"
[[ -r "$XDG_CONFIG_HOME/dotfiles/local.zsh" ]] && source "$XDG_CONFIG_HOME/dotfiles/local.zsh"

# opencode
export PATH=$HOME/.opencode/bin:$PATH

# Interactive plugins — sourced LAST (zsh-syntax-highlighting must come after every
# other ZLE widget/keybinding; zsh-autosuggestions just before it). zsrc compiles each.
zsrc "$ZSH_PLUGIN_DIR/zsh-autosuggestions/zsh-autosuggestions.zsh"
zsrc "$ZSH_PLUGIN_DIR/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

# zprof
