#!/usr/bin/env bash
#
# Idempotent setup script for macOS dotfiles in ~/.env/macos.
#
# Usage:
#   ./macos/setup.sh          # link dotfiles only (backs up existing real files)
#   ./macos/setup.sh --brew   # also install Brewfile packages, apps, and fonts

set -euo pipefail

ENV_DIR="${ENV_DIR:-$HOME/.env}"
MACOS_DIR="$ENV_DIR/macos"

if [[ "$(uname -s)" != "Darwin" ]]; then
	echo "Error: macos/setup.sh is intended for macOS (Darwin)." >&2
	exit 1
fi

# Optionally install Homebrew packages and apps
if [[ "${1:-}" == "--brew" ]]; then
	if ! command -v brew >/dev/null 2>&1; then
		echo "Error: Homebrew not found. Install it from https://brew.sh first." >&2
		exit 1
	fi
	echo "Installing packages from $MACOS_DIR/Brewfile..."
	brew bundle --file="$MACOS_DIR/Brewfile"
fi

# Safely symlink src -> dst, backing up any existing non-symlink file once
link_file() {
	local src="$1"
	local dst="$2"

	mkdir -p "$(dirname "$dst")"

	if [[ -L "$dst" ]]; then
		local current
		current="$(readlink "$dst")"
		if [[ "$current" == "$src" ]]; then
			echo "ok    $dst -> $src"
			return 0
		fi
		rm "$dst"
	elif [[ -e "$dst" ]]; then
		local backup="${dst}.bak.$(date +%Y%m%d%H%M%S)"
		echo "bak   $dst -> $backup"
		mv "$dst" "$backup"
	fi

	ln -s "$src" "$dst"
	echo "link  $dst -> $src"
}

echo "Linking macOS configs from $MACOS_DIR..."

# Zsh
link_file "$MACOS_DIR/zsh/zprofile" "$HOME/.zprofile"
link_file "$MACOS_DIR/zsh/zshrc"    "$HOME/.zshrc"

# Shared readline/libedit vi-mode
link_file "$ENV_DIR/editrc"         "$HOME/.editrc"

# Vim (macOS wrapper that sources ~/.env/vimrc + fixes clipboard)
link_file "$MACOS_DIR/vim/vimrc"    "$HOME/.vimrc"

# Ghostty
link_file "$MACOS_DIR/ghostty/config" "$HOME/.config/ghostty/config"

# Starship prompt
link_file "$MACOS_DIR/starship/starship.toml" "$HOME/.config/starship.toml"

# Hammerspoon (app switching & window snapping)
link_file "$MACOS_DIR/hammerspoon/init.lua" "$HOME/.hammerspoon/init.lua"

# Karabiner-Elements (Caps Lock -> Esc / Ctrl+Option)
link_file "$MACOS_DIR/karabiner/karabiner.json" "$HOME/.config/karabiner/karabiner.json"

echo ""
echo "Done! Next steps:"
echo "  1. Open Ghostty (and validate config: ghostty +validate-config)"
echo "  2. Open Hammerspoon and grant Accessibility permission in System Settings"
echo "  3. Open Raycast (optional: bind Cmd+Space or Opt+Space as your rofi replacement)"
echo "  4. Open Karabiner-Elements (optional: turns Caps Lock into Esc on tap, Ctrl+Opt on hold)"
