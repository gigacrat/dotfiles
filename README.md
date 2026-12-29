# dotfiles

GNU Stow packages for an Omarchy Linux (Quattro / 4.x) system. The `omp` and
`tern` packages can also seed a [Windows](#windows) machine.

## Setup

This repo is public. A pre-commit hook in `.githooks/` runs `gitleaks` on
staged changes and refuses the commit if it finds a secret or if `gitleaks` is
missing. Git does not run hooks from a clone automatically; enable it once per
clone:

```bash
omarchy pkg add gitleaks
git config core.hooksPath .githooks
```

## Usage

Run these from the repo root — `.stowrc` supplies `--dir`, `--target` and
`--no-folding`, and Stow only reads it from the current directory.

```bash
cd ~/Projects/dotfiles
stow hypr      # link
stow -D hypr   # unlink
stow -R hypr   # relink, e.g. after adding, removing or renaming files
stow */        # link every package
```

`--no-folding` is required, not cosmetic, which is why `.stowrc` pins it.
Without it Stow collapses `~/.config/hypr` into a single symlink pointing at
this repo, and every `*.bak.<timestamp>` that Omarchy drops during an upgrade
lands inside the repo as untracked junk. With it, `~/.config/hypr` stays a real
directory holding per-file symlinks, and Omarchy's backups stay outside version
control.

Because links are per file, deleting or renaming a file here leaves a dangling
symlink in `~/.config/hypr` until you run `stow -R`.

Use `stow --adopt <package>` only when the live files are already known to be
byte-identical to the package copies; it overwrites package contents with
whatever is in the target.

## Windows

Install Git, a JetBrainsMono Nerd Font, Tern and omp. Then copy the configs as
a starting point:

```powershell
git clone https://github.com/gigacrat/dotfiles.git $HOME\Projects\dotfiles
cd $HOME\Projects\dotfiles
mkdir -Force $HOME\.omp\agent, $env:APPDATA\Tern
Copy-Item -Recurse -Force omp\.omp\agent\* $HOME\.omp\agent
Copy-Item -Recurse -Force tern\.config\tern\* $env:APPDATA\Tern
```

The copies are independent of the repo, so the Windows configs can differ.
Copying again overwrites any changes made there.

Sign in to omp's providers with `/login`; credentials are not in this repo.

## Packages

### `agents`

Global instructions for coding agents, kept in one file:
`omp/.omp/agent/RULES.md`. `.agents/AGENTS.md` is a relative symlink to it, and
every other path below is a relative symlink to `.agents/AGENTS.md`, so a
single `stow agents` points each tool's expected location at the same text.

| Path | Read by |
|------|---------|
| `.agents/AGENTS.md` | tools following the `.agents` convention |
| `.claude/CLAUDE.md` | Claude Code |
| `.codex/AGENTS.md` | Codex |
| `.config/opencode/AGENTS.md` | OpenCode |
| `.gemini/GEMINI.md` | Gemini CLI |

omp reads `RULES.md` itself, from the `omp` package. When a user-level
`AGENTS.md` has the same text, omp keeps that copy and drops `RULES.md`, whose
rules it would otherwise treat as always-apply. `disabledExtensions` in its
`config.yml` turns off user-level `AGENTS.md` files to prevent that.
Project-level `AGENTS.md` files still load.

### `claude`

| File | Why it's tracked |
|------|------------------|
| `.config/systemd/user/claude-login-refresh.service` | Renews Claude Code's access token once it lapses, so the Omarchy agents panel keeps reading live limits |
| `.config/systemd/user/claude-login-refresh.timer` | Runs the service every 10 minutes |

After stowing, enable the timer:

```bash
systemctl --user daemon-reload
systemctl --user enable --now claude-login-refresh.timer
```

### `hypr`

| File | Why it's tracked |
|------|------------------|
| `hyprland.lua` | Omarchy's loader plus `require("hypr.windows")`, so a fresh checkout loads `windows.lua` |
| `bindings.lua` | Scrolling-layout bindings: column focus/swap, width toggle, relative workspace switching, the `scratch` special workspace |
| `input.lua` | `caps:swapescape` + `compose:ralt`, `repeat_delay`, `follow_mouse = 0`, `focus_on_close = 2`, `cursor.no_warps` |
| `looknfeel.lua` | Scrolling layout, `rounding = 8`, column widths |
| `windows.lua` | Tiles Omarchy's `floating-window` apps and omacalc into the scroll at half width; drops Omarchy's own terminals to font size 8 (via Alacritty IPC) so the 81-column logo fits |
| `scripts/toggle_scratch_window.sh` | Bound to `SUPER+semicolon`: moves the active window into or out of `scratch` |

`hyprland.lua` is the one tracked file that is otherwise stock, and tracking it
has a cost. Omarchy's migrations recognise an untouched config file by its
`sha256sum` and update it to the new default; this copy no longer matches, so
`require` lines Omarchy adds to the stock loader for new features will not
arrive on their own. After an Omarchy upgrade, compare and merge by hand:

```bash
diff /usr/share/omarchy/config/hypr/hyprland.lua hypr/.config/hypr/hyprland.lua
```

### `omp`

| File | Why it's tracked |
|------|------------------|
| `.omp/agent/config.yml` | Model roles, fallback chains, advisor model, auto-prewalk and interface settings |
| `.omp/agent/RULES.md` | Global instructions for every coding agent (see `agents`): coding style, git workflow and commit messages. omp's task subagents receive this file but not `AGENTS.md` |

omp saves settings changes through the symlink, so they show up here as a
plain `git diff`. `~/.omp/agent` also holds credentials, session history and
caches, so never add the whole directory.

### `starship`

| File | Why it's tracked |
|------|------------------|
| `.config/starship.toml` | Prompt symbol `◆` in yellow instead of Omarchy's bold cyan `❯`; error symbol `✗` in bold red instead of bold cyan |

### `tern`

| File | Why it's tracked |
|------|------------------|
| `.config/tern/plugins/vertical-tabs/` | Tern plugin: wider three-line vertical tab rows showing the directory, agent status bars, and a collapse toggle |
| `.config/tern/themes/nightscape.css` | Tern theme matching the Nightscape system theme |
| `.config/tern/settings.json` | Appearance, fonts and keybindings. Copied, not stowed |

Tern saves settings by replacing `settings.json`, which turns a symlink into a
regular file, so Stow ignores it. Copy it by hand, then run **Reload settings**
from the command palette (Ctrl+Shift+P):

```bash
# repo to machine
cp tern/.config/tern/settings.json ~/.config/tern/
# machine to repo, after changing settings in Tern
cp ~/.config/tern/settings.json tern/.config/tern/
```

Ctrl+Shift+H toggles the collapsed tab list. The `ctrl+space>f` tree opens
finders: **a**ll, **c**ommands, **d**irectory, **f**iles, **g**rep the project,
**h**osts, **p**anes and **s**essions. `ctrl+space` then `h`, `j`, `k` or `l`
moves focus between blocks.

### `tmux`

| File | Why it's tracked |
|------|------------------|
| `.config/tmux/tmux.conf` | Ctrl+Space as the only prefix (Ctrl+b unbound), plus custom bindings |

Both started as copies of Omarchy's templates, which have changed since. To
see what Omarchy's current defaults would add or remove:

```bash
diff /usr/share/omarchy/config/tmux/tmux.conf tmux/.config/tmux/tmux.conf
diff /usr/share/omarchy/config/starship.toml starship/.config/starship.toml
```

## What is deliberately NOT tracked

Omarchy ships eight user config files in `/usr/share/omarchy/config/hypr/`.
Only files that have actually diverged from those defaults belong here.

- **`autostart.lua`** — byte-identical to the shipped default. Left as a real
  file, it stays on Omarchy's update path; tracked, every upgrade to it would
  land here as a diff to review.

- **`monitors.lua`** — machine-specific. Holds only `omarchy_gdk_scale` and
  `omarchy_monitor_scale`, which change with the current display setup.

- **`hyprsunset.conf`, `xdph.conf`** — read by separate processes (`hyprsunset`,
  xdg-desktop-portal), not by Hyprland. Currently stock.

- **`.luarc.json`** — editor/LSP config, shipped by Omarchy.

## Notes

Omarchy's update migrations edit config files with `cp` and `cat >>`, which
write *through* a symlink rather than replacing it. So an upgrade that modifies
a tracked file shows up here as a plain `git diff` rather than a broken link.
That is the intended failure mode — review the diff, keep or revert.

Empty-looking override files are not deletable: `hyprland.lua` loads them with
`require("hypr.looknfeel")` and friends, and the module path resolves only to
`~/.config/hypr/`, with no fallback to the packaged copy. Deleting one is a hard
config error.
