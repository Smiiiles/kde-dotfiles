## Install

    curl -fsSL https://github.com/Smiiiles/kde-dotfiles/archive/refs/tags/v$VERSION.tar.gz | tar xz -C /tmp && bash /tmp/kde-dotfiles-$VERSION/install.sh

Add `--sddm` after `install.sh` to also switch the login screen to the rice's SDDM theme. The installer installs all packages it needs with dnf, builds Panel Colorizer, installs the widgets, and backs up everything it overwrites to `~/rice-backup-DATE` first.

## What's new in $VERSION

$CHANGES

## Supported

Fedora and Nobara only (the installer uses dnf), KDE Plasma 6.8 on Wayland. Tested on x86_64.

## Files

$FILES

Fonts, weather icons, wallpapers and the SDDM background can't be redistributed under their licenses, so they aren't included. See the README for where to get each one.

**Full changelog:** [CHANGELOG.md](https://github.com/Smiiiles/kde-dotfiles/blob/main/CHANGELOG.md)
