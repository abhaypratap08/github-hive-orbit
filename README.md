# GitHub Hive Orbit

A customizable, hexagonal GitHub contribution widget for **Quickshell** and Wayland desktops. GitHub Hive Orbit brings your contribution history, weekly activity trends, current streak, and top programming languages to your desktop in a compact, interactive visualization.

Designed for minimal desktop setups, with a dark interface, configurable appearance, and a radial visualization that keeps your GitHub activity within reach.

\<!-- Replace preview\.png with an actual screenshot of the widget. -->

\<p align="center">   \<a href="[https://github.com/abhaypratap08/github-hive-orbit/stargazers](https://github.com/abhaypratap08/github-hive-orbit/stargazers)">     \<img src="[https://img.shields.io/github/stars/abhaypratap08/github-hive-orbit?style=flat-square](https://img.shields.io/github/stars/abhaypratap08/github-hive-orbit?style=flat-square)" alt="GitHub Stars">   \</a>   \<a href="[https://github.com/abhaypratap08/github-hive-orbit/issues](https://github.com/abhaypratap08/github-hive-orbit/issues)">     \<img src="[https://img.shields.io/github/issues/abhaypratap08/github-hive-orbit?style=flat-square](https://img.shields.io/github/issues/abhaypratap08/github-hive-orbit?style=flat-square)" alt="GitHub Issues">   \</a>   \<img src="[https://img.shields.io/badge/platform-Wayland-blue?style=flat-square](https://img.shields.io/badge/platform-Wayland-blue?style=flat-square)" alt="Wayland">   \<img src="[https://img.shields.io/badge/built%20with-Quickshell-8CCFFF?style=flat-square](https://img.shields.io/badge/built%20with-Quickshell-8CCFFF?style=flat-square)" alt="Quickshell">   \<img src="[https://img.shields.io/badge/language-QML-orange?style=flat-square](https://img.shields.io/badge/language-QML-orange?style=flat-square)" alt="QML"> \</p>

## Features

- **Hexagonal Contribution Map** — A 61-cell hexagonal spiral representing GitHub contribution activity, with today's cell highlighted.
- **52-Week Activity Orbit** — A radial visualization of weekly contribution totals.
- **Contribution Streak** — Displays your current consecutive contribution streak.
- **Programming Languages** — Aggregates language usage from your owned, non-fork repositories and displays the leading languages proportionally.
- **GitHub Integration** — Retrieves contribution calendar and repository information through the GitHub GraphQL API.
- **Automatic Refresh** — Periodically updates contribution information without requiring a manual restart.
- **Customizable Appearance** — Configure accent colors, widget dimensions, and desktop positioning.
- **Position Locking** — Lock the widget in place or move it when unlocked.
- **Persistent Settings** — Stores widget preferences locally.
- **Wayland Integration** — Uses Quickshell's layer-shell support to integrate with compatible Wayland compositors.

## Preview

Add a screenshot of the running widget to the repository root:

```text
github-hive-orbit/
├── preview.png
├── shell.qml
├── README.md
└── ...
```

The preview image should show the complete widget against your desktop wallpaper.

## Requirements

| Dependency                                   | Purpose                                 |
| -------------------------------------------- | --------------------------------------- |
| [Quickshell](https://quickshell.org/)        | Desktop widget framework                |
| Qt 6 / QtQuick                               | QML rendering and UI                    |
| [GitHub CLI](https://cli.github.com/) (`gh`) | GitHub authentication and API access    |
| `jq`                                         | JSON processing and settings management |
| Wayland compositor                           | Desktop integration                     |

Compatible environments include Wayland compositors such as Hyprland and Sway, subject to their layer-shell support.

## Installation

### 1. Clone the repository

```fish
mkdir -p ~/.config/quickshell
git clone https://github.com/abhaypratap08/github-hive-orbit.git ~/.config/quickshell/github-hive-orbit
```

### 2. Install dependencies

On Arch Linux:

```fish
sudo pacman -S --needed quickshell github-cli jq
```

### 3. Authenticate with GitHub

```fish
gh auth login
```

Verify your authentication:

```fish
gh auth status
```

The widget uses your authenticated GitHub CLI session. Do not place personal access tokens directly in `shell.qml` or commit credentials to the repository.

### 4. Launch the widget

```fish
quickshell -c github-hive-orbit
```

If the configuration is already running, restart the existing instance rather than launching another copy.

## Wayland Focus and Layer Behavior

GitHub Hive Orbit uses the Wayland layer-shell system to position itself on the desktop.

When configured on the **Bottom layer**, the widget appears behind normal application windows. This is useful for desktop overlays, but Wayland compositors generally prevent background-layer surfaces from receiving keyboard focus.

As a result, direct keyboard interaction with the username field may not work while the widget is on the Bottom layer.

### Changing usernames

If the widget's username field cannot receive keyboard input:

1. Open the widget's configuration or settings interface, if available.

2. Alternatively, edit the locally persisted settings file:

   ```text
   ~/.config/quickshell/github-hive-orbit/settings.json
   ```

3. Restart the widget after changing the settings.

**Advanced:** Developers can experiment with moving the widget to a higher layer in `shell.qml`. However, this may change its stacking order, focus behavior, and interaction with normal windows.

## Configuration

Widget preferences are stored locally:

```text
~/.config/quickshell/github-hive-orbit/settings.json
```

The settings file is managed by the widget. Its exact schema depends on the current implementation, so preserve existing keys when editing it manually.

Available customization options include:

- Widget position
- Widget dimensions
- Accent color
- Position locking
- Automatic refresh behavior
- Refresh interval, where supported by the installed version

For implementation-specific settings, inspect `shell.qml` and the generated settings file.

## Autostart

You can launch GitHub Hive Orbit automatically when your Wayland session starts.

### Hyprland

Add the following native Hyprland directive to a configuration file that is loaded by your session:

```ini
exec-once = quickshell -c github-hive-orbit
```

This uses Hyprland's native `exec-once` directive, which launches the command once when the compositor session starts.

**Important for Lua-based configurations:** Do not assume that a framework exposes `hl.exec_once()` or `hl.exec()`. Those are framework-specific APIs, not universal Hyprland Lua functions. If your configuration is generated through a Lua framework, use that framework's documented mechanism for adding native Hyprland directives.

### Sway

Add this to your Sway configuration:

```ini
exec quickshell -c github-hive-orbit
```

## Built With

- **QML** — Declarative user interface.
- **QtQuick Canvas** — Custom hexagonal and radial visualizations.
- **Quickshell** — Wayland desktop integration.
- **GitHub GraphQL API** — Contribution and repository data.
- **GitHub CLI** — Authentication and API access.
- **jq** — JSON processing.

## Project Structure

```text
github-hive-orbit/
├── shell.qml       # Main widget implementation
├── README.md       # Project documentation
└── ...
```

## Troubleshooting

### GitHub data is not loading

Verify that GitHub CLI is authenticated:

```fish
gh auth status
```

Then test API access:

```fish
gh api graphql -f query='{ viewer { login } }'
```

### Widget is already running

Avoid starting duplicate instances. Inspect existing Quickshell processes and restart the existing configuration.

### Widget is not visible

Check the Quickshell logs and confirm that the configuration launches without QML errors. Also verify its layer-shell placement and screen positioning.

### Qt version mismatch

Quickshell may need rebuilding after a Qt update, particularly when the installed binary was built against a different Qt version.

Check installed versions:

```fish
pacman -Q quickshell qt6-base
```

## Contributing

Contributions, bug reports, and suggestions are welcome.

1. Fork the repository.
2. Create a feature branch.
3. Make your changes.
4. Test the widget on a Wayland compositor.
5. Submit a pull request describing the changes.

Please keep the interface lightweight, maintain consistent visual styling, and avoid introducing unnecessary dependencies.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.

---

\<p align="center">
&#x20; \<b>GitHub Hive Orbit\</b>\<br>
&#x20; Your GitHub activity, always within orbit.
\</p>
