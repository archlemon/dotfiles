#!/usr/bin/env bash
#
# Bootstrap a new Arch Linux or macOS machine from these dotfiles.
#
# Usage:
#   bash <(curl -fsSL https://raw.githubusercontent.com/archlemon/dotfiles/main/install.sh) [options]
#   ./install.sh [options]
#
# Run ./install.sh --help for options and the list of steps.

set -euo pipefail

REPO="${DOTFILES_REPO:-archlemon/dotfiles}"
ALL_STEPS="bootstrap git dotfiles packages flatpak npm pipx ohmyzsh rust shell services settings"

ASSUME_YES=0
DRY_RUN=0
SKIP=""
ONLY=""

usage() {
  cat <<EOF
Usage: install.sh [options]

Sets up a new machine from $REPO with chezmoi.
Every step is idempotent, so the script is safe to re-run.

Options:
  -y, --yes          Don't prompt: pass --noconfirm to yay and -y to flatpak
  -n, --dry-run      Print the commands without running them
  -s, --skip STEP    Skip a step (repeatable, or comma separated)
  -o, --only STEP    Run only these steps (repeatable, or comma separated)
  -h, --help         Show this help

Steps, in order:
  bootstrap  Arch: git, base-devel, yay, chezmoi. macOS: Homebrew, chezmoi
  git        Prompt for global git user.name and user.email if unset
  dotfiles   chezmoi init --apply $REPO (or chezmoi apply if already set up)
  packages   Arch: yay -S arch-packages.txt. macOS: brew formulae and casks
  flatpak    Add Flathub and install flatpak-list.txt (Linux only)
  npm        Set npm prefix to ~/.npm-global and install npm-packages.txt
  pipx       Install pipx-packages.txt
  ohmyzsh    Install Oh My Zsh, keeping the managed .zshrc
  rust       rustup default stable, if no toolchain is installed
  shell      Make zsh the login shell
  services   Linux: enable docker and add \$USER to the docker group
  settings   Linux: run ~/.config/local-settings.sh. macOS: dnsmasq config

Environment:
  DOTFILES_REPO      Repo passed to chezmoi init (default: archlemon/dotfiles)
EOF
}

if [[ -t 1 ]]; then
  C_BLUE=$'\033[1;34m' C_YELLOW=$'\033[1;33m' C_RED=$'\033[1;31m' C_GREEN=$'\033[1;32m' C_RESET=$'\033[0m'
else
  C_BLUE="" C_YELLOW="" C_RED="" C_GREEN="" C_RESET=""
fi

step() { printf '\n%s==> %s%s\n' "$C_BLUE" "$*" "$C_RESET"; }
info() { printf '    %s\n' "$*"; }
warn() { printf '%swarning:%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
die() { printf '%serror:%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

run() {
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '    + %s\n' "$*"
  else
    "$@"
  fi
}

run_remote() {
  local shell=$1 url=$2
  shift 2
  if [[ $DRY_RUN -eq 1 ]]; then
    printf '    + %s <(curl -fsSL %s) %s\n' "$shell" "$url" "$*"
  else
    "$shell" -c "$(curl -fsSL "$url")" "$@"
  fi
}

add_steps() {
  local var=$1 value=$2 s
  for s in ${value//,/ }; do
    case " $ALL_STEPS " in
      *" $s "*) ;;
      *) die "unknown step '$s' (expected one of: $ALL_STEPS)" ;;
    esac
    printf -v "$var" '%s %s' "${!var}" "$s"
  done
}

while [[ $# -gt 0 ]]; do
  case $1 in
    -y | --yes) ASSUME_YES=1 ;;
    -n | --dry-run) DRY_RUN=1 ;;
    -s | --skip) [[ $# -ge 2 ]] || die "$1 needs a step"; add_steps SKIP "$2"; shift ;;
    --skip=*) add_steps SKIP "${1#*=}" ;;
    -o | --only) [[ $# -ge 2 ]] || die "$1 needs a step"; add_steps ONLY "$2"; shift ;;
    --only=*) add_steps ONLY "${1#*=}" ;;
    -h | --help) usage; exit 0 ;;
    *) die "unknown option '$1' (see --help)" ;;
  esac
  shift
done

wanted() {
  case " $SKIP " in *" $1 "*) return 1 ;; esac
  [[ -z $ONLY ]] && return 0
  case " $ONLY " in *" $1 "*) return 0 ;; esac
  return 1
}

[[ $EUID -ne 0 ]] || die "run as your normal user, not root (sudo is used where needed)"

case "$(uname -s)" in
  Darwin) OS=macos ;;
  Linux)
    if [[ -f /etc/arch-release ]] || have pacman; then
      OS=arch
    else
      die "unsupported Linux distribution: only Arch-based systems are supported"
    fi
    ;;
  *) die "unsupported OS: $(uname -s)" ;;
esac

list_file() {
  local name=$1 src
  if [[ -f "$HOME/.config/$name" ]]; then
    printf '%s\n' "$HOME/.config/$name"
    return
  fi
  if have chezmoi && src="$(chezmoi source-path 2>/dev/null)" && [[ -f "$src/dot_config/$name" ]]; then
    printf '%s\n' "$src/dot_config/$name"
    return
  fi
  return 1
}

read_list() {
  local file line
  LIST=()
  if ! file="$(list_file "$1")"; then
    warn "$1 not found; apply the dotfiles first"
    return 1
  fi
  while IFS= read -r line || [[ -n $line ]]; do
    line="${line%%#*}"
    line="${line//[[:space:]]/}"
    [[ -n $line ]] && LIST+=("$line")
  done <"$file"
  if [[ ${#LIST[@]} -eq 0 ]]; then
    info "$1 is empty"
    return 1
  fi
  info "${#LIST[@]} entries from $file"
}

load_brew() {
  local b
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x $b ]]; then
      eval "$("$b" shellenv)"
      return 0
    fi
  done
  return 1
}

step_bootstrap() {
  if [[ $OS == arch ]]; then
    run sudo pacman -Syu --needed --noconfirm git base-devel chezmoi
    if ! have yay; then
      local tmp
      tmp="$(mktemp -d)"
      run git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
      if [[ $DRY_RUN -eq 0 ]]; then
        (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
      else
        info "+ (cd $tmp/yay-bin && makepkg -si --noconfirm)"
      fi
      rm -rf "$tmp"
    else
      info "yay already installed"
    fi
  else
    if ! load_brew; then
      if [[ $ASSUME_YES -eq 1 ]]; then
        export NONINTERACTIVE=1
      fi
      run_remote /bin/bash https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh
      load_brew || [[ $DRY_RUN -eq 1 ]] || die "Homebrew install finished but brew was not found"
    else
      info "Homebrew already installed"
    fi
    have chezmoi || run brew install chezmoi
  fi
}

step_git() {
  have git || [[ $DRY_RUN -eq 1 ]] || die "git is not installed; run the bootstrap step"
  local key value
  for key in user.name user.email; do
    value="$(git config --global --get "$key" 2>/dev/null || true)"
    if [[ -n $value ]]; then
      info "$key already set: $value"
      continue
    fi
    if [[ $DRY_RUN -eq 1 ]]; then
      info "+ git config --global $key <prompted>"
      continue
    fi
    if [[ $ASSUME_YES -eq 1 || ! -t 0 ]]; then
      warn "$key not set; run: git config --global $key \"...\""
      continue
    fi
    read -rp "    git $key: " value
    if [[ -z $value ]]; then
      warn "$key left unset"
      continue
    fi
    run git config --global "$key" "$value"
  done
}

step_dotfiles() {
  have chezmoi || [[ $DRY_RUN -eq 1 ]] || die "chezmoi is not installed; run the bootstrap step"
  local src=""
  if have chezmoi; then
    src="$(chezmoi source-path 2>/dev/null || true)"
  fi
  if [[ -n $src && -d $src/.git ]]; then
    info "source already at $src"
    run chezmoi apply
  else
    run chezmoi init --apply "$REPO"
  fi
}

step_packages() {
  if [[ $OS == arch ]]; then
    have yay || [[ $DRY_RUN -eq 1 ]] || die "yay is not installed; run the bootstrap step"
    read_list arch-packages.txt || return 0
    local flags=(-S --needed --sudoloop)
    if [[ $ASSUME_YES -eq 1 ]]; then
      flags+=(--noconfirm --answerclean None --answerdiff None --answeredit None)
    fi
    run yay "${flags[@]}" "${LIST[@]}"
  else
    if read_list brew-formulaes.txt; then
      run brew install "${LIST[@]}" || warn "some formulae failed to install"
    fi
    if read_list brew-casks.txt; then
      run brew install --cask "${LIST[@]}" || warn "some casks failed to install"
    fi
  fi
}

step_flatpak() {
  if [[ $OS != arch ]]; then
    info "skipped: Linux only"
    return 0
  fi
  have flatpak || [[ $DRY_RUN -eq 1 ]] || { warn "flatpak not installed; skipping"; return 0; }
  read_list flatpak-list.txt || return 0
  run flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  local flags=(install --noninteractive)
  if [[ $ASSUME_YES -eq 1 ]]; then
    flags+=(-y)
  fi
  run flatpak "${flags[@]}" flathub "${LIST[@]}"
}

step_npm() {
  if ! have npm; then
    if [[ $OS == arch ]]; then
      run sudo pacman -S --needed --noconfirm npm
    else
      run brew install node
    fi
  fi
  run mkdir -p "$HOME/.npm-global"
  run npm config set prefix "$HOME/.npm-global"
  read_list npm-packages.txt || return 0
  run npm install -g "${LIST[@]}"
}

step_pipx() {
  if ! have pipx; then
    if [[ $OS == arch ]]; then
      run sudo pacman -S --needed --noconfirm python-pipx
    else
      run brew install pipx
    fi
  fi
  read_list pipx-packages.txt || return 0
  local p
  for p in "${LIST[@]}"; do
    run pipx install "$p" || warn "pipx install $p failed"
  done
}

step_ohmyzsh() {
  if [[ -d "$HOME/.oh-my-zsh" ]]; then
    info "Oh My Zsh already installed"
    return 0
  fi
  if ! have zsh; then
    if [[ $OS == arch ]]; then
      run sudo pacman -S --needed --noconfirm zsh
    else
      run brew install zsh
    fi
  fi
  run_remote sh https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh "" --unattended --keep-zshrc
}

step_rust() {
  if ! have rustup; then
    warn "rustup not installed; skipping"
    return 0
  fi
  if rustup default >/dev/null 2>&1; then
    info "default toolchain already set: $(rustup default)"
    return 0
  fi
  run rustup default stable
}

step_shell() {
  local zsh_path current
  zsh_path="$(command -v zsh || true)"
  if [[ -z $zsh_path ]]; then
    warn "zsh not installed; skipping"
    return 0
  fi
  if [[ $OS == macos ]]; then
    current="$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{print $2}')"
  else
    current="$(getent passwd "$USER" | cut -d: -f7)"
  fi
  if [[ $current == "$zsh_path" || $(basename "$current") == zsh ]]; then
    info "login shell is already zsh"
    return 0
  fi
  if ! grep -qxF "$zsh_path" /etc/shells; then
    warn "$zsh_path is not in /etc/shells; add it, then run: chsh -s $zsh_path"
    return 0
  fi
  run chsh -s "$zsh_path"
}

step_services() {
  if [[ $OS != arch ]]; then
    info "skipped: Linux only"
    return 0
  fi
  if ! have docker; then
    warn "docker not installed; skipping"
    return 0
  fi
  run sudo systemctl enable --now docker.service
  if id -nG "$USER" | tr ' ' '\n' | grep -qx docker; then
    info "$USER already in docker group"
  else
    run sudo usermod -aG docker "$USER"
    info "log out and back in for the docker group to take effect"
  fi
}

step_settings() {
  if [[ $OS == arch ]]; then
    local script="$HOME/.config/local-settings.sh"
    if [[ ! -x $script ]]; then
      warn "$script not found; apply the dotfiles first"
    elif [[ -z ${DBUS_SESSION_BUS_ADDRESS:-} ]]; then
      warn "no D-Bus session; run $script from inside your desktop session"
    else
      run "$script"
    fi
  else
    local conf
    conf="$(brew --prefix)/etc/dnsmasq.conf"
    run mkdir -p "$(dirname "$conf")"
    run touch "$conf"
    local line
    for line in "listen-address=127.0.0.1" "port=35353" "address=/.localhost/127.0.0.1"; do
      if [[ $DRY_RUN -eq 1 ]]; then
        info "+ ensure '$line' in $conf"
      elif ! grep -qxF "$line" "$conf"; then
        printf '%s\n' "$line" >>"$conf"
      fi
    done
    if have dnsmasq || [[ -x "$(brew --prefix)/sbin/dnsmasq" ]]; then
      run sudo brew services restart dnsmasq
    else
      warn "dnsmasq not installed; skipping service start"
    fi
  fi
}

MODE="$OS"
if [[ $DRY_RUN -eq 1 ]]; then
  MODE="$MODE, dry run"
fi
printf '%sdotfiles installer%s (%s)\n' "$C_GREEN" "$C_RESET" "$MODE"

if [[ $OS == macos ]]; then
  load_brew || true
fi

FAILED=""
for s in $ALL_STEPS; do
  wanted "$s" || continue
  step "$s"
  set +e
  (
    set -e
    "step_$s"
  )
  rc=$?
  set -e
  if [[ $rc -ne 0 ]]; then
    warn "step '$s' failed (exit $rc)"
    FAILED="${FAILED:+$FAILED,}$s"
  fi
  if [[ $OS == macos ]]; then
    load_brew || true
  fi
done

if [[ -n $FAILED ]]; then
  printf '\n%sFinished with failures:%s %s\n' "$C_RED" "$C_RESET" "$FAILED"
  printf 'Fix the errors above, then re-run with: --only %s\n' "$FAILED"
  exit 1
fi

printf '\n%sDone.%s Open a new terminal (or log out and back in) to pick up the changes.\n' "$C_GREEN" "$C_RESET"
