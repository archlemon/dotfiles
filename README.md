# dotfiles

Personal dotfiles for Arch Linux (Hyprland) and macOS, managed with
[chezmoi](https://www.chezmoi.io/).

## Install

On a fresh machine, run the installer as your normal user (not root):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/archlemon/dotfiles/main/install.sh)
```

Or from a clone:

```bash
git clone https://github.com/archlemon/dotfiles.git ~/.local/share/chezmoi
~/.local/share/chezmoi/install.sh
```

Some files are encrypted with [age](https://age-encryption.org/). Before the
`dotfiles` step, copy the age identity from the password manager to
`~/.config/chezmoi/key.txt` (mode `600`), or `chezmoi apply` fails to decrypt
them.

The installer detects Arch or macOS and runs these steps in order. Every step
is idempotent, so it's safe to re-run after a failure or to pick up new
packages.

| Step        | Arch                                                       | macOS                                  |
| ----------- | ---------------------------------------------------------- | -------------------------------------- |
| `bootstrap` | `git`, `base-devel`, `chezmoi`, builds `yay` from the AUR  | Homebrew, `chezmoi`                    |
| `git`       | Prompts for global `user.name` and `user.email` if unset   | same                                   |
| `dotfiles`  | `chezmoi init --apply archlemon/dotfiles`                  | same                                   |
| `packages`  | `yay -S --needed` everything in `arch-packages.txt`        | `brew-formulaes.txt`, `brew-casks.txt` |
| `flatpak`   | Adds Flathub, installs `flatpak-list.txt`                  | skipped                                |
| `npm`       | Sets npm prefix to `~/.npm-global`, installs `npm-packages.txt` | same                              |
| `pipx`      | Installs `pipx-packages.txt`                               | same                                   |
| `ohmyzsh`   | Installs Oh My Zsh, keeping the managed `.zshrc`           | same                                   |
| `rust`      | `rustup default stable` if no toolchain is set             | same                                   |
| `shell`     | `chsh` to zsh                                              | same                                   |
| `services`  | Enables `docker.service`, adds you to the `docker` group   | skipped                                |
| `settings`  | Runs `~/.config/local-settings.sh` (needs a desktop session) | dnsmasq config (see below)           |

Options:

```bash
./install.sh --dry-run               # print what would run
./install.sh --yes                   # no prompts (yay --noconfirm, flatpak -y)
./install.sh --only packages,flatpak # run selected steps
./install.sh --skip services         # run everything else
```

When piping from curl, pass options after the command:
`bash <(curl -fsSL .../install.sh) --yes`. Set `DOTFILES_REPO` to install
from a fork.

After it finishes, log out and back in so the login shell and `docker` group
take effect. A few machine-specific steps remain manual; see
[Manual setup](#manual-setup).

## What's included

| Path                                   | What                                               |
| -------------------------------------- | -------------------------------------------------- |
| `.zshrc`, `.profile`                   | zsh with Oh My Zsh, PATH, aliases                  |
| `.tmux.conf`                           | tmux                                               |
| `.config/nvim`                         | Neovim, based on kickstart.nvim                    |
| `.config/hypr`                         | Hyprland (Lua config, templated per host)          |
| `.config/waybar`                       | Waybar config, theme and scripts (templated per host) |
| `.config/wofi`, `wofi-search.sh`       | Launcher and web search menu                       |
| `.config/mako`                         | Notifications                                      |
| `.config/ghostty`, `.config/kitty`     | Terminals                                          |
| `.config/btop`                         | btop                                               |
| `.config/gtk-*`, `qt5ct`, `qt6ct`, `xsettingsd`, `.gtkrc-2.0` | Catppuccin Mocha theming    |
| `.config/Code - OSS`, `Cursor`, `Antigravity`, `sublime-text` | Editor settings and keybindings |
| `.config/firefox-userjs/user.js`       | Firefox prefs, copied into a profile by hand       |
| `.local/bin`                           | `nn` (new note), `np` (open last note), `godot-nvim.sh` |
| `.config/*.txt`                        | Package lists used by the installer                |
| `.claude`, `.agents/skills`            | Claude Code settings, hooks and skills; `CLAUDE.md` and `settings.json` are encrypted |

### Package lists

| File                         | Installed with           |
| ---------------------------- | ------------------------ |
| `~/.config/arch-packages.txt` | `yay` (repo and AUR)    |
| `~/.config/flatpak-list.txt` | `flatpak` from Flathub   |
| `~/.config/brew-formulaes.txt` | `brew install`         |
| `~/.config/brew-casks.txt`   | `brew install --cask`    |
| `~/.config/npm-packages.txt` | `npm install -g`         |
| `~/.config/pipx-packages.txt` | `pipx install`          |

One package per line. Edit the source copy with `chezmoi edit`, then
`./install.sh --only packages` to install additions.

### Per-host config

`hyprland.lua.tmpl` and `waybar/config.jsonc.tmpl` switch on
`.chezmoi.hostname`: Hyprland picks monitors, scaling and workspace layout,
Waybar picks its output and the backlight and battery modules. Known hosts are
`matt-b650iax`, `framework` and `matt-z13`; any other host gets the defaults.
Add a branch to both templates when setting up a new machine.

Machine-local shell config goes in `~/.zshrc.local` and `~/.profile.local`,
which `.zshrc` and `.profile` source if present (`.profile.local` last, so it
can override shared aliases). chezmoi doesn't manage
either, so put machine-specific aliases and env vars there instead of
committing them.

## Day to day

```bash
chezmoi edit ~/.zshrc     # edit the source copy
chezmoi diff              # preview changes
chezmoi apply             # write changes to $HOME
chezmoi add ~/.config/foo # start managing a file
chezmoi re-add            # pull edits made directly in $HOME back into the source
chezmoi update            # git pull and apply
chezmoi cd                # open a shell in the source repo
```

### Aliases

Defined in `.profile`:

```
l        lvim
v        vim
n        nvim
suspend  systemctl suspend
hexit    hyprctl dispatch exit
hl       start-hyprland
update   yay -Syu --noconfirm && flatpak update -y && npm -g update && needrestart
mbat     battery level of the Logitech mouse via upower
cnt      cn --config ~/.continue/config.yaml
wbr      restart waybar
```

## Manual setup

### Firefox

Copy `~/.config/firefox-userjs/user.js` into the profile directory shown under
`about:support` > Application Basics > Profile Directory, then restart Firefox.

### Trackball drag threshold (Hyprland, Godot)

Stops simple clicks on a trackball from registering as drags in Godot. Find the
device name with `hyprctl devices`, then create
`/etc/libinput/local-overrides.quirks`:

```
[Godot Trackball Drag Protection]
MatchName=logitech-mx-ergo-1
AttrEventCode=-EV_ABS;ABS_X;ABS_Y
DragThreshold=15
```

### macOS dnsmasq for `*.localhost`

The `settings` step does this on macOS. To do it by hand, add the following to
`$(brew --prefix)/etc/dnsmasq.conf`:

```
listen-address=127.0.0.1
port=35353
address=/.localhost/127.0.0.1
```

Then start the service:

```bash
sudo brew services start dnsmasq
```
