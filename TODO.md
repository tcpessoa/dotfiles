# TODO

## packages: Linux

Everything is `brew bundle` now, which also runs under Linuxbrew, so a Linux host
mostly needs `setup/os/linux` (installing Linuxbrew) and a `zsh/.config/zsh/os/linux.zsh`.
Casks are macOS-only: give a Linux machine `DOTFILES_GUI=0`, or guard casks with
`if OS.mac?` in the Brewfiles. Deferred until there is a Linux box to provision.

## Secrets out of env.local

Plan: Bitwarden CLI, loaded lazily in init.zsh (on first use, not per shell) so
startup stays fast. Today env.local is outside the repo (~/.config/dotfiles,
mode 600), but it still exports every token to every process the shell starts.

## Usage re-check (due 2027-01-07)

On 2026-12-07 everything with zero uses in shell history (2026-08-31 to
2026-12-07, this machine) and no caller (key binding, tmux bind, hook, script,
work-repo Makefile or CI) was removed:

- zsh: aliases brewup gcnv proj pproj ve va dockersh; every alias in the old
  kubectl-aliases.zsh and docker-aliases.zsh except the 13 used ones now in
  aliases.zsh (`git log --diff-filter=D -- zsh/.config/zsh` for the old files).
- bin: llmc, test-sound, timer.
- packages: vale (work); mole pass pinentry-mac stripe typst yt-dlp qpdf vhs
  (blazar only, still in personal.Brewfile).

Kept on request despite zero uses: lss lsm ht datee, every function in
functions.zsh, kanagawa.conf, mitmproxy, hf, opentofu on blazar, and the
borderline ones (habits, nasm/ninja/pkgconf, libpq, DBeaver, VS Code,
sweet-home3d, tmux-jump on prefix j).

Startup then: 34 ms before, 32 ms after (`repeat 20 zsh -i -c exit`, old and new
config interleaved). Aliases defined: 201 before, 33 after.

To check, in zsh. It lists what was typed since the cut and no longer exists; a
removed name showing up means it was still needed:

```zsh
cut=$(date -j -f %F 2026-12-07 +%s); awk -v c=$cut '/^: [0-9]+:[0-9]+;/ { split($0, h, ";"); split(h[1], t, ":"); if (t[2]+0 >= c) { sub(/^[^;]*;/, ""); split($0, w, " "); print w[1] } }' ~/.local/state/zsh/history | sort | uniq -c | sort -rn | while read n w; do [[ $w == */* || $w == *=* || $w == [0-9.]* ]] && continue; whence -- "$w" >/dev/null || print "$n $w"; done
```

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
