# macOS Environment

Keyboard-first macOS setup tailored for an ex-Arch/i3 workflow: **Ghostty** + **Zsh (vi mode)** + **Hammerspoon** + **Raycast** + optional **Karabiner-Elements**.

## Quick Start

```zsh
# Install Homebrew packages, apps, and fonts + link all configs:
~/.env/macos/setup.sh --brew

# Or only symlink dotfiles (existing files are backed up as *.bak.*):
~/.env/macos/setup.sh
```

After running `setup.sh`:
1. Launch **Hammerspoon** and grant **Accessibility** permission in *System Settings → Privacy & Security → Accessibility* (and enable *Launch at login*).
2. Launch **Raycast** and optionally rebind Spotlight (`Cmd+Space`) to Raycast as your `rofi` replacement.
3. Launch **Karabiner-Elements** (optional) to make **Caps Lock** act as `Escape` on tap and `Ctrl+Option` on hold — giving you a single-key `$mod` just like i3.

## Shortcut Cheatsheet

`Mod` = `Ctrl+Option` (or **hold Caps Lock** if Karabiner-Elements is enabled).

### App Switching & Layouts (Hammerspoon)

| Shortcut | Action |
| :--- | :--- |
| `Mod + Return` | Focus **Ghostty** in current Desktop (opens a new window here if none; cycles if 2+) |
| `Mod + c` | Focus **Firefox** in current Desktop (opens a new window here if none) |
| `Mod + k` | Focus **KeePassXC** in current Desktop (brings/opens it here) |
| `Mod + d` | Focus **Discord** in current Desktop (brings/opens it here) |
| `Mod + Tab` | Jump back to previous app (i3-style back-and-forth) |
| `Mod + w` | **Side-by-side preset**: Firefox left + Ghostty right in current Desktop |
| `Mod + h` / `Left` | Snap focused window to **left half** |
| `Mod + l` / `Right` | Snap focused window to **right half** |
| `Mod + m` / `Up` | **Maximize** focused window |
| `Mod + g` / `Down` | **Center** focused window (80%×80%) |
| `Mod + 1..9, 0` | Switch to **Desktop 1–10** (back-and-forth; enable *Switch to Desktop 1–10* in macOS Keyboard Shortcuts) |
| `Mod + Shift + n` | Rename the current Desktop in the menu bar indicator |
| `Mod + Shift + Left/Right` | Move window to previous/next display |
| `Mod + Shift + r` | Reload Hammerspoon config |

### Fast Terminal Switching (Ghostty)

| Shortcut | Action |
| :--- | :--- |
| `Ctrl + \`` | Toggle global **Quick Terminal** (drop-down scratchpad from any app) |
| `Cmd + T` | New tab |
| `Cmd + 1..9` | Jump directly to tab 1–9 |
| `Ctrl + Tab` / `Ctrl + Shift + Tab` | Next / previous tab |
| `Cmd + \`` | Cycle Ghostty windows |
| `Cmd + D` / `Cmd + Shift + D` | Split pane right / down |
| `Cmd + Opt + h/j/k/l` (or arrows) | Move focus between splits |
| `Cmd + Shift + Enter` | Zoom / unzoom active split |
| `Cmd + Ctrl + h/j/k/l` | Resize active split |
| `Cmd + =` | Equalize splits |

## Local Machine Overrides

Put machine-specific shell config in `~/.config/zshrc` or `~/.config/zprofile` (matching the Linux `~/.config/bashrc` convention).

## Optional macOS Tweaks for Vim / Keyboard Users

Run these if you want snappier key repeat in Vim/terminal (requires logout/login):

```zsh
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false
```
