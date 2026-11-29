# KDE Plasma rice

Plasma 6.7 on Wayland (Fedora/Nobara). Made on a 14" laptop at 159% scaling.

## Install

    bash install.sh

Add --sddm to also switch the login screen to SDDM with the rice's own login theme, built on sddm-astronaut-theme. It needs a background image that isn't included, see below.

Everything the installer overwrites is backed up to ~/rice-backup-DATE first. Your own global shortcuts are kept; the rice's shortcuts are added on top.

Weather widgets default to Stockholm. Set your own location in each widget's settings.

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

Panel Colorizer by luisbocanegra, sddm-astronaut-theme by Keyitdev, Papirus icons by the Papirus team, the Utterly Round Dark window decoration (GPL-2.0, license included in its folder), BackgroundManager by Narukami.

Written with Claude Opus 5.5 (Medium).

## License

GPL-2.0-or-later, see `LICENSE`. Third-party parts keep their own licenses.
