# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- Removed the `90-keep-kde-nobara.conf` dnf exclude and `nobara-community-wallpapers` swap from `install.sh` now that `kde-nobara` 6.8.4-1+ requires `nobara-community-wallpapers`. The installer now cleans up any old exclude file and upgrades or installs `kde-nobara` directly.

## [1.1.0] - 2026-12-10

### Added

- Own splash screen (`io.github.smiiiles.splash`): navy to black gradient, Nobara logo and a thin accent-blue progress bar. Comes with its `ksplashrc` setting, plus `plasmarc` so the Plasma style comes along too.

### Fixed

- On Nobara, `install.sh` now keeps `kde-nobara` installed. Nobara's `nobara-community-wallpapers` package removes it on update, which reset the rice to Breeze (square bottom panel, Breeze tray icons, Breeze splash). The installer swaps it back and excludes that package from dnf.

## [1.0.0] - 2026-11-29

### Added

- First release: the whole KDE Plasma 6 rice with an installer that installs every package with dnf, builds Panel Colorizer, installs the widgets and backs up everything it overwrites first. `--sddm` also switches the login screen.

[unreleased]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/Smiiiles/kde-dotfiles/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/Smiiiles/kde-dotfiles/releases/tag/v1.0.0
