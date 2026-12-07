# Neon Plasmoid — Home Assistant for KDE Plasma 6

A native KDE Plasma 6 plasmoid applet (`org.kde.plasma.homeassistant`) for controlling [Home Assistant](https://www.home-assistant.io/) entities with toggles, sliders, and action buttons from your desktop, panel, or **System Tray** flyout.

## Features

- **System Tray Flyout**: Registered as a System Tray applet (`X-Plasma-NotificationArea: true`). Left-clicking the tray icon opens/closes the flyout popup and silently refreshes entity states.
- **Desktop & Panel Support**: Works directly on the desktop (full view) or pinned to any panel.
- **Toggle, Slider & Action Controls**:
  - **Lights** (`light`): On/off toggle + brightness slider (`0–100%`) for dimmable lights.
  - **Switches & Booleans** (`switch`, `input_boolean`, `automation`, `siren`): On/off toggle.
  - **Fans** (`fan`): On/off toggle + speed percentage slider.
  - **Covers & Valves** (`cover`, `valve`): Open/close toggle + position slider.
  - **Numbers** (`input_number`, `number`): Value slider respecting server `min`, `max`, `step`, and `unit_of_measurement`.
  - **Media Players** (`media_player`): Power toggle + volume slider.
  - **Climate & Humidifiers** (`climate`, `humidifier`): Power toggle + target temperature/humidity slider.
  - **Locks** (`lock`): Lock/unlock toggle.
  - **Actions** (`scene`, `script`, `button`, `input_button`): One-click Activate / Run button.
- **Bundled Monochrome SVG Icons**: Ships with crisp 24×24 monochrome SVG glyphs under `contents/icons/` that automatically adapt to your Plasma light/dark color scheme and highlight color, independent of system icon themes.
- **Built-in Entity Browser**: Fetch and search entities directly from your Home Assistant server inside the widget's configuration dialog, customize display names, reorder entities, or override each entity's control mode (`Auto`, `Toggle`, `Slider`, `Toggle + Slider`).
- **Zero External Dependencies**: Pure QML + JavaScript using Home Assistant's REST API.

## Requirements

- KDE Plasma 6 (`kpackagetool6`)
- A Home Assistant instance with a Long-Lived Access Token

## Installation

```bash
git clone https://github.com/draumaz/neon-plasmoid.git
cd neon-plasmoid
chmod +x install.sh uninstall.sh
./install.sh
```

To upgrade an existing installation and reload Plasma **without losing your saved URL, access token, or configured entities**:

```bash
./install.sh --reload
```

To uninstall:

```bash
./uninstall.sh
```

## Adding to the System Tray

1. Right-click the **System Tray** (or its expand arrow) and choose **Configure System Tray…**.
2. Open the **Entries** tab and locate **Home Assistant**.
3. Set its visibility to **Always shown** (or **Shown when relevant**) and click **Apply**.
4. **Left-click** the Home Assistant icon in the System Tray to open the flyout.

You can also add it to your desktop or panel via **Add Widgets… → Home Assistant**.

## Configuration

1. Open the widget's configuration (click the gear icon in the flyout header, or right-click the widget → **Configure Home Assistant…**).
2. In the **Connection** tab:
   - Enter your **Server URL** (e.g., `http://homeassistant.local:8123` or `https://ha.example.com`).
   - Enter a **Long-Lived Access Token** (in Home Assistant: click your profile in the bottom-left → **Security** → **Long-Lived Access Tokens** → **Create Token**).
   - Click **Test Connection** to verify connectivity, then click **Apply**.
3. In the **Entities** tab:
   - Click **Fetch Entities** to browse and add entities from your server, or type an entity ID manually (e.g., `light.living_room`).
   - Optionally set a custom display name, control mode, or reorder entities, then click **OK** / **Apply**.

## Testing Standalone

You can preview the widget in a standalone window without restarting Plasma:

```bash
plasmawindowed org.kde.plasma.homeassistant
```

## License

This project is licensed under the [MIT License](LICENSE).
