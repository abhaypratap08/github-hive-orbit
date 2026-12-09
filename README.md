# GitHub & LeetCode Hive Orbit

A premium, glassmorphic Wayland desktop widget for Quickshell that visualizes your GitHub contributions and LeetCode submission history in a unified hexagonal heatmap.

![Screenshot](screenshot.png) <!-- Add your screenshot here! -->

## Features
- **Unified Hive Heatmap:** Teal hexes for GitHub, Orange (`#FB8924`) for LeetCode. Split hexes show days where you did both!
- **Dual Inputs:** Independent tracking for both platforms.
- **Hyprland Dwindle Layout:** Beautiful 1:1 split at the bottom showing your top languages for both platforms.
- **Customizable:** Right-click menu to change GitHub accent colors, resize, and lock position.
- **Wallpaper Layer:** Sits on the Wayland `Bottom` layer so it never overlaps your browser or open windows.

## ⚠️ Important Note on Wayland
Because this widget runs on the **Bottom layer** (so it sits on your wallpaper), Wayland compositors block keyboard input to it for security reasons. 
To change your usernames, you must edit the settings file directly:
`~/.config/quickshell/github-hive-orbit/settings.json`
*(Change the `"usernameInput"` and `"lcUsernameInput"` fields, then restart the widget).*

## Dependencies
- [Quickshell](https://quickshell.org/)
- `gh` (GitHub CLI) - Must be authenticated (`gh auth login`)
- `curl`
- `jq` (For saving settings)
- A Wayland compositor (Hyprland, Sway, etc.)

## Installation
1. Clone this repository into your Quickshell config directory:
   ```bash
   git clone https://github.com/YOUR_USERNAME/github-hive-orbit.git ~/.config/quickshell/github-hive-orbit
