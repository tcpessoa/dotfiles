# TODO

## packages: Linux

Everything is `brew bundle` now, which also runs under Linuxbrew, so a Linux host
mostly needs `setup/os/linux` (installing Linuxbrew) and a `zsh/.config/zsh/os/linux.zsh`.
Casks are macOS-only: give a Linux machine `DOTFILES_GUI=0`, or guard casks with
`if OS.mac?` in the Brewfiles. Deferred until there is a Linux box to provision.

## provisioning: improvements queue (2026-08-31 review)

Ranked by payoff; each stands alone.

### 1. ~~Brewfiles~~ — done (layered: base, profile, machine).

### 2. ~~`dot update` entrypoint~~ — done (`dot doctor | diff | update`).

### 3. CI smoke test
GitHub Action: `/bin/bash -n` + shellcheck over install/setup/packages scripts,
then `./install --dry-run` with a scratch HOME and
DOTFILES_MACHINE/DOTFILES_PROFILE set (no stubs needed any more). Optional macOS runner
job running the real flow end-to-end (runners ship with brew). Guards the
bare-machine path, which is exercised least and breaks most.

### 4. Secrets out of plaintext env.local
Plan: Bitwarden CLI, lazy-loaded in init.zsh (fetch on first use, not per
shell) so startup stays fast. Today env.local is outside the repo
(~/.config/dotfiles, mode 600), but it still exports every token to every
process the shell starts.

### 5. Smaller
- `mise` could replace nvm + the ensure_node deferral machinery with one brew
  formula. Toolchain change, not a cleanup — only if nvm chafes.

## Rex (Superlogical) — next

Ghostty + tmux stay the default. Moving to Rex should be a switch, not a rewrite:

- OSC 7501 (Program Status): `ESC ] 7501 ; state=<idle|working|done|blocked|error|clear>:app=…:title=<base64>:msg=<base64> ST`,
  `kind=permission|question|auth` with `blocked`. No token. Each report replaces the
  record, so repeat app/title every time. `working`/`blocked` drop at the next OSC 133
  prompt mark; `done`/`error` stay.
  Wire-in point: `set_state` in bin/.local/bin/claude-tmux-title (running → working,
  paused → blocked kind=permission, done → done, clear → clear). Its early
  `[ -z "$TMUX" ] && exit 0` has to move below the non-tmux backends.
  A zsh preexec/precmd pair could report long commands the same way.
- OSC 7577 (Program Resume): body signed with SHA-256 of `body:` + `$OSC7577_TOKEN`
  (plain hash, lowercase hex). Claude Code is resumed by the hook `rex skill setup`
  installs. nvim needs `rex.set("resume.trust.nvim", { command = { "nvim", "-S",
  rex.match.under("~/.local/state/nvim/sessions") } })` in ~/.config/rex/init.lua
  plus a SessionWritePost autocmd that emits the report.
- tmux inside Rex: unset OSC7577_TOKEN in tmux panes (the spec forbids passing the
  outer token to nested programs).
- Detection: only `OSC7577_TOKEN` is documented. Not documented: TERM_PROGRAM,
  tmux passthrough, zsh shell integration.
- Docs: https://www.superlogical.com/rex/docs/build/program-status,
  https://www.superlogical.com/rex/docs/build/program-resume
