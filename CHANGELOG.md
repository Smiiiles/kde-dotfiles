# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.4] - 2027-01-02

### Changed

- Setting brightness to 0% (with the brightness keys or Plasma's brightness slider) now turns the built-in screen off completely instead of stopping at KWin's minimum backlight level (`1`). `brightness-hold.py` waits for KWin's fade to settle, then drops `/sys/class/backlight/*/brightness` to `0` through `systemd-logind`. The screen stays off if you move the mouse or type, and turns back on as soon as you raise brightness above 0%.

## [1.3.3] - 2026-12-28

### Fixed

- The brightness keys now adjust KDE's brightness instead of writing to the backlight like they did before. KDE held onto an old setting because of that, and once an app like mpv used HDR, it set the screen back to that previous value. The brightness slider now responds to the keys as well. Since `brightness-osd.sh` and `brightnessctl` aren't needed anymore, they've been removed.

## [1.3.2] - 2026-12-28

### Changed

- When you hold down the 5% and the 1% brightness keys, they now repeat at half the speed. All of them now use `brightness-hold.service`, so the plain keys don't rely on keyboard repeat speed anymore.

## [1.3.1] - 2026-12-28

### Fixed

- Holding down Shift with a brightness key repeats again, in 1% increments and at the same pace as the 5% keys. In 1.3.0, you had to hit it once for each step since KDE won't repeat shortcuts that start a command. A little service named `brightness-hold.service` is handling the repeating now.

## [1.3.0] - 2026-12-28

### Changed

- The installer just sets up the brightness keys on laptops that have a screen built in, and puts `brightnessctl` on them. For desktops, KDE takes care of brightness on its own. If an older version already messed with those keys on a desktop, the installer will put them back to what KDE normally uses.

### Added

- Added `tray-net-auto.service` (`home/.local/bin/tray-net-auto.py`) to watch NetworkManager over D-Bus and move the Networks tray icon (`org.kde.plasma.networkmanagement`) into the hidden tray popup while an Ethernet connection is active, restoring it to the visible tray on Wi-Fi or disconnect.

### Fixed

- When you press Shift+F3/F4 (1% brightness steps), it just continues from where the F3/F4 (5% steps) stopped. Prior to this fix, those two went through KDE's handler, which keeps track of its own brightness value, meaning the screen could jump back to a previous level.
- The brightness keys now cut off just above 0, meaning they can't lower the brightness completely.
- The System age widget (`install-date`) now uses the oldest of the birth time of `/` and the date of `/etc/machine-id`. Before, it could restart from zero when `/` was moved to a new subvolume or disk.
- Added `Easy Effects` to `hiddenItems` on both system trays so EasyEffects 8 (Qt6, which registers StatusNotifierItem ID `Easy Effects` instead of `easyeffects` / `com.github.wwmm.easyeffects`) stays in the hidden tray popup instead of showing permanently in the panel.
- Bundled the `Nobara` Plasma desktop theme (`home/.local/share/plasma/desktoptheme/Nobara`) and colour scheme (`home/.local/share/color-schemes/Nobara.colors`) directly in the repo, and cleared `~/.cache/plasma_theme_*.kcache` on install. Plasma loads user-local themes before `/usr/share`, so the bottom panel and taskbar stay rounded even if a Nobara update removes `kde-nobara` or on plain Fedora without it.

## [1.2.0] - 2026-12-19

### Added

- `install.sh` now symlinks `audio-headset-battery` and `audio-headphones-battery` (plus `-symbolic`) in `~/.local/share/icons/hicolor/*/status/` to Papirus-Dark's `audio-headphones` icons so Bluetooth headsets show a headphone icon in the Power & Battery popup.

### Fixed

- The start icon is white on every machine. The rice uses `nobara-logo-icon-white`, which wasn't in the repo, so on a clean install KDE fell back to the coloured Nobara logo. The icon now comes with the rice.
- `install.sh` installs every package Panel Colorizer needs to build. KConfig, Kirigami, KWindowSystem and LayerShellQt were missing, so the installer stopped there on a clean system.
- `io.github.smiiiles.battpct` now resolves the hidden stock `org.kde.plasma.battery` applet from the parent `systemtray` model (`hiddenModel.sourceModel`), toggles its native popup via `systemTrayState.setActiveApplet`, keeps `preferredRepresentation: compactRepresentation` with a `fullRepresentation` stub so Plasma 6 renders the tray icon, and filters out phantom `ELAN2514` I2C touchscreen/stylus battery entries from the popup.
- Removed the `90-keep-kde-nobara.conf` dnf exclude and `nobara-community-wallpapers` swap from `install.sh` now that `kde-nobara` 6.8.4-1+ requires `nobara-community-wallpapers`. The installer now cleans up any old exclude file and upgrades or installs `kde-nobara` directly.

## [1.1.0] - 2026-12-10

### Added

- Own splash screen (`io.github.smiiiles.splash`): navy to black gradient, Nobara logo and a thin accent-blue progress bar. Comes with its `ksplashrc` setting, plus `plasmarc` so the Plasma style comes along too.

### Fixed

- On Nobara, `install.sh` now keeps `kde-nobara` installed. Nobara's `nobara-community-wallpapers` package removes it on update, which reset the rice to Breeze (square bottom panel, Breeze tray icons, Breeze splash). The installer swaps it back and excludes that package from dnf.

## [1.0.0] - 2026-11-29

### Added

- First release: the whole KDE Plasma 6 rice with an installer that installs every package with dnf, builds Panel Colorizer, installs the widgets and backs up everything it overwrites first. `--sddm` also switches the login screen.

[unreleased]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.3.4...HEAD
[1.3.4]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.3.3...v1.3.4
[1.3.3]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.3.2...v1.3.3
[1.3.2]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.3.1...v1.3.2
[1.3.1]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.2.0...v1.3.0
[1.2.0]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/Smiiiles/kde-dotfiles/releases/tag/v1.0.0
