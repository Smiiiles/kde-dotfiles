<h1 align="center">KDE Plasma rice</h1>

<p align="center">
  <a href="https://github.com/Smiiiles/kde-dotfiles/releases/latest"><img src="https://img.shields.io/github/v/release/Smiiiles/kde-dotfiles" alt="Latest release"></a>
  <a href="https://github.com/Smiiiles/kde-dotfiles/stargazers"><img src="https://img.shields.io/github/stars/Smiiiles/kde-dotfiles" alt="GitHub stars"></a>
  <a href="https://github.com/Smiiiles/kde-dotfiles/commits/main"><img src="https://img.shields.io/github/last-commit/Smiiiles/kde-dotfiles" alt="Last commit"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/Smiiiles/kde-dotfiles" alt="License"></a>
  <a href="https://ko-fi.com/smiiles"><img src="https://img.shields.io/badge/Ko--fi-support-FF5E5B?logo=kofi&logoColor=white" alt="Support on Ko-fi"></a>
</p>

Plasma 6.8 on Wayland (Fedora/Nobara). Made on a 14" laptop at 159% scaling.

## Screenshots

![Desktop with the top bar, clock and dock](docs/screenshots/desktop.png)

**Terminal (kitty and fastfetch)**

![Terminal with fastfetch](docs/screenshots/terminal.png)

**Top bar**

![Top bar with system stats and tray](docs/screenshots/topbar.png)

**Taskbar with a maximized window**

![Taskbar with a maximized window](docs/screenshots/taskbar.png)

**Start menu**

![Start menu with search and power buttons](docs/screenshots/start-menu.png)

**Login screen (`--sddm`)**

![Login screen](docs/screenshots/login.jpg)

## Installing it

    bash install.sh

Add --sddm to also switch the login screen to SDDM with the rice's own login theme, built on sddm-astronaut-theme. It needs a background image that isn't included, see below.

Everything the installer overwrites is backed up to ~/rice-backup-DATE first. Your own global shortcuts are kept; the rice's shortcuts are added on top.

The brightness keys (5%, or 1% if you hold Shift, and both repeat while held down) are only set up on laptops that have a screen built in. KDE manages the brightness on desktops on its own.

Weather widgets default to Stockholm. Set your own location in each widget's settings.

The `Nobara` Plasma style and colour scheme are bundled under `~/.local/share`, so the rounded panel look works on Fedora too and survives `kde-nobara` package updates. On Nobara the installer still ensures `kde-nobara` is installed for the matching system assets.

## Not included

- Google Sans isn't freely licensed, so it's not bundled. Install it yourself or the panels fall back to your default font.
- Weather icons for the Desk HUD: from [RainWeather](https://www.deviantart.com/xenium-art/art/RainWeather-832869418) by xenium-ART (CC BY-NC-SA 3.0). Extract the PNG icons from the .rmskin (it is a zip) into `~/.local/src/deskhud/contents/images/rw/`, named by Weather.com icon code (`0.png` to `47.png`, plus `na.png`), then run `kpackagetool6 -t Plasma/Applet -u ~/.local/src/deskhud`.
- Weather icons for the clock wallpaper: from [Simple Clock 2.0](https://rainmeterthemes.com/rainmeter-skins/simple-clock-rainmeter/) by StarLender. Put them in `~/.local/src/clockwallpaper/contents/images/`, named by OpenWeatherMap icon code (`01d.png`, `01n.png` and so on, plus `3200.png` for unknown), then run `kpackagetool6 -t Plasma/Wallpaper -u ~/.local/src/clockwallpaper`.
- The Desk HUD weather font is ITC Avant Garde Gothic Pro, a commercial Monotype font. Without it the widget uses your default font.
- Wallpapers: corselis black and corselis blue by alexandr on the [Wallpaper Engine Workshop](https://steamcommunity.com/workshop/browse/?appid=431960&searchtext=corselis). Export them to PNG and put them in `~/.local/share/wallpapers/` as `corselis-black.png` and `corselis-blue.png`.
- Login screen background: the SDDM theme needs [this wallpaper from wallhaven](https://wallhaven.cc/w/3zl86y), which isn't included. Download it, run `install.sh --sddm`, then copy it in under the exact name `bluenightsky.jpg`: `sudo cp ~/Downloads/wallhaven-3zl86y.jpg /usr/share/sddm/themes/sddm-astronaut-theme/Backgrounds/bluenightsky.jpg`. Without it the login screen has no wallpaper. The installer warns you if it's missing.
- The SDDM theme is built on [Keyitdev/sddm-astronaut-theme](https://github.com/Keyitdev/sddm-astronaut-theme), which `install.sh --sddm` clones. The rice's own `Main.qml`, login form, buttons, icons and `Themes/rice.conf` are copied on top. GPL-3.0, license included in `sddm/sddm-astronaut-theme/`.
- The BetterDiscord settings and the BackgroundManager config are under home/.config/BetterDiscord. Install BetterDiscord and the [BackgroundManager plugin](https://github.com/Naru-kami/BackgroundManager-plugin) by Narukami yourself.

## Credits

Panel Colorizer by luisbocanegra, Nobara Plasma style and colour scheme by GloriousEggroll / Nobara Project (GPL-2.0-or-later), sddm-astronaut-theme by Keyitdev, Papirus icons by the Papirus team, the Utterly Round Dark window decoration (GPL-2.0, license included in its folder), BackgroundManager by Narukami.

## Notes

- Built for my own setup and fixed when I have time. Issues and pull requests are welcome. If something breaks, say which Plasma version and distro you use, and include the output of `install.sh`. That helps a lot when trying to reproduce it.

## Contributing

Bug reports, ideas and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains how to get started. Everyone taking part in the project is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Support

If it's useful to you, starring the repo or buying me a coffee on [Ko-fi](https://ko-fi.com/smiiles) helps keep it going.

Questions, bugs or feature requests: open an [issue](https://github.com/Smiiiles/kde-dotfiles/issues), or email [smiles.foil072@passinbox.com](mailto:smiles.foil072@passinbox.com).

## License

GPL-2.0-or-later, see [LICENSE](LICENSE). Third-party parts keep their own licenses.

Written with Claude Opus 5.5 (Medium).
