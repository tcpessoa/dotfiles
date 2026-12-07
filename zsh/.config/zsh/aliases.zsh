# ALIASES
# Trimmed to what shell history shows in use (see TODO.md, "Usage re-check").
alias szsh="source ~/.config/zsh/.zshrc"
alias v='nvim'
alias c='claude'
alias oc='opencode'

### USEFUL TERMINAL
#### [l]ist all files with git status, directories first (dot files and directories first), alpabetically
alias l='# List all files with git status, directories first (dot files and directories first)
eza --color=always --long --git --icons=always --no-user --no-permissions --group-directories-first --all --sort=name --time-style=long-iso'
#### ls [s]ize - Show files sorted by size (largest first), directories last
alias lss='# Show files sorted by size (largest first), directories last
eza --color=always --long --icons=always --no-user --no-permissions --sort size -r -a --time-style=long-iso --group-directories-last'
#### ls [s]ize [t]otal - calculates size of directories, can be slow
alias lsst='# Show files and directories sorted by size with directory size calculation (can be slow)
eza --color=always --long --icons=always --no-user --no-permissions --sort size -r -a --total-size --time-style=long-iso'
#### ls [m]odified
alias lsm='# Show files sorted by modified date (newest first)
eza --color=always --long --icons=always --no-user --no-permissions --sort modified -r -a --time-style=long-iso'

#### [h]istory [t]ime
alias ht="fc -rlt '%Y-%m-%d %H:%M:%S' 1"

### DOCKER
alias dcps="docker compose ps"
alias dcpsp="docker compose ps --format=json | jq -r '. | [.Name, \"\(.State) \(.Health | if . == \"healthy\" then \"(healthy)\" else \"\" end)\"] | @tsv' | (echo -e \"Name\tStatus\"; cat) | column -t"

### KUBE
alias k=kubectl
alias kx="kubectx"
alias kns="kubens"
alias kaf='kubectl apply -f'
alias keti='kubectl exec -t -i'
alias kga='kubectl get all'
alias kgp='kubectl get pods'
alias kgpa='kubectl get pods --all-namespaces'
alias kgpw='kgp --watch'
alias kdp='kubectl describe pods'
alias kgd='kubectl get deployment'
alias kdd='kubectl describe deployment'
alias kgj='kubectl get job'
alias kdelj='kubectl delete job'
alias klf='kubectl logs -f'

### TMUX
alias ta='tmux a'
alias tls='tmux ls'

### LAZYGIT
alias lg='lazygit'

### Utils
#### [date] [e]nhanced
alias datee='echo "Today 📅"; echo "- Week: $(date +%Y-W%V)"; echo "- Quarter: $(date +%Y)-Q$((($(date +%m | sed "s/^0*//") - 1) / 3 + 1))"; echo "- Month: $(date +%B)"; echo "- Left in year: $(($(date -j -f "%Y-%m-%d" "$(date +%Y)-12-31" +%j) - $(date +%j)))"'
#### [habits] streak tracker
alias habits='habits-streak.py ~/code/my-vault/02-Areas/habits/habit-tracking.md'
