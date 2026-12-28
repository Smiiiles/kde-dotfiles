#!/bin/bash
set -e
R=$(cd "$(dirname "$0")" && pwd)
echo "This replaces your Plasma look and panels, and adds the rice's shortcuts to yours. Files it overwrites are backed up first."
read -rp "Continue? [y/N] " a
case "$a" in y|Y) ;; *) exit 0 ;; esac

# The brightness keys are only for laptops. Anywhere else KDE keeps handling brightness itself.
BRIGHT=0
case "$(hostnamectl chassis 2>/dev/null)" in
  laptop|convertible|detachable) [ -n "$(ls -A /sys/class/backlight 2>/dev/null)" ] && BRIGHT=1 ;;
esac

echo "Installing packages"
sudo dnf install -y kitty cava fastfetch python3 rsync git gcc gcc-c++ cmake extra-cmake-modules libplasma-devel \
  'cmake(KF6CoreAddons)' 'cmake(KF6Package)' 'cmake(KF6Config)' 'cmake(KF6KirigamiPlatform)' 'cmake(KF6WindowSystem)' 'cmake(LayerShellQt)' \
  python3-dbus python3-gobject gettext papirus-icon-theme plasma-milou kf6-kirigami-addons
[ "$BRIGHT" = 0 ] || sudo dnf install -y brightnessctl

if grep -qi nobara /etc/os-release; then
  sudo rm -f /etc/dnf/libdnf5.conf.d/90-keep-kde-nobara.conf
  echo "Ensuring kde-nobara (Nobara Plasma style and colours) is installed"
  if rpm -q kde-nobara >/dev/null 2>&1; then
    sudo dnf upgrade -y --setopt=obsoletes=False kde-nobara
  else
    sudo dnf install -y kde-nobara
  fi
fi

echo "Building Panel Colorizer"
rm -rf ~/.cache/plasma-panel-colorizer
git clone --depth 1 https://github.com/luisbocanegra/plasma-panel-colorizer.git ~/.cache/plasma-panel-colorizer
(cd ~/.cache/plasma-panel-colorizer && ./install.sh)

echo "Copying files"
T=$(mktemp -d)
cp -a "$R/home/." "$T/"
grep -rlI /home/USER "$T" | while read -r f; do sed -i "s|/home/USER|$HOME|g" "$f"; done
BK=~/rice-backup-$(date +%Y%m%d-%H%M%S)
# Version 1.3.0 had the 1% brightness keys in these, brightness-hold.py has them now
OLD=(~/.local/share/applications/net.local.brightness-osd.sh-[34].desktop)
if [ "$BRIGHT" = 0 ]; then
  echo "No laptop screen found, skipping the brightness keys"
  rm -f "$T"/.local/bin/brightness-* "$T"/.config/systemd/user/brightness-hold.service "$T"/.local/share/applications/net.local.brightness-osd.sh*.desktop
  systemctl --user disable --now brightness-hold.service 2>/dev/null || true
  OLD=(~/.local/bin/brightness-osd.sh ~/.local/bin/brightness-hold.py ~/.config/systemd/user/brightness-hold.service ~/.local/share/applications/net.local.brightness-osd.sh*.desktop)
elif ! grep -q OmniBook /sys/class/dmi/id/product_name 2>/dev/null; then
  # Shift+F3/F4 only match the brightness keys on the HP OmniBook. Elsewhere they would block apps' own Shift+F3.
  sed -i -E 's/^(down|up)=Shift\+F[34]\\t/\1=/' "$T/.config/kglobalshortcutsrc"
fi
for f in "${OLD[@]}"; do
  if [ -f "$f" ]; then mkdir -p "$BK/$(dirname "${f#"$HOME"/}")"; mv "$f" "$BK/${f#"$HOME"/}"; fi
done
systemctl --user stop plasma-plasmashell.service 2>/dev/null || true
rm -f ~/.cache/plasma_theme_*.kcache
rsync -a --backup --backup-dir="$BK" --exclude .config/kglobalshortcutsrc "$T/" "$HOME/"

echo "Merging shortcuts"
if [ -f "$T/.config/kglobalshortcutsrc" ]; then
  mkdir -p "$BK/.config" ~/.config
  [ -f ~/.config/kglobalshortcutsrc ] && cp ~/.config/kglobalshortcutsrc "$BK/.config/"
  python3 - "$T/.config/kglobalshortcutsrc" ~/.config/kglobalshortcutsrc "$BRIGHT" << 'PYEOF'
import os, sys
new, cur, bright = sys.argv[1:4]
def load(p):
    secs = {}
    if not os.path.isfile(p):
        return secs
    sec = None
    for line in open(p, encoding="utf-8", errors="replace"):
        s = line.rstrip("\n")
        if s.startswith("["):
            sec = s
            secs.setdefault(sec, {})
        elif sec and "=" in s:
            k, v = s.split("=", 1)
            secs[sec][k] = v
    return secs
base, rice = load(cur), load(new)
if bright == "0":
    osd = "[services][net.local.brightness-osd.sh"
    had = any(sec.startswith(osd) for sec in base)
    for d in (base, rice):
        for sec in [sec for sec in d if sec.startswith(osd) or sec == "[brightness-hold]"]:
            del d[sec]
    pd = "[org_kde_powerdevil]"
    for k in [k for k in rice.get(pd, {}) if "Screen Brightness" in k]:
        del rice[pd][k]
        # An earlier install changed KDE's own brightness keys, set them back to default
        cur_v = base.get(pd, {}).get(k, "").split(",")
        if had and len(cur_v) > 1 and (cur_v[0] == "none" or cur_v[0].startswith(("Shift+F3", "Shift+F4"))):
            base[pd][k] = ",".join([cur_v[1]] + cur_v[1:])
for n in (3, 4):
    base.pop(f"[services][net.local.brightness-osd.sh-{n}.desktop]", None)
for sec, kv in rice.items():
    base.setdefault(sec, {}).update(kv)
with open(cur, "w", encoding="utf-8") as f:
    f.write("\n\n".join(sec + "\n" + "\n".join(f"{k}={v}" for k, v in kv.items()) for sec, kv in base.items()) + "\n")
PYEOF
fi
rm -rf "$T"
chmod +x ~/.local/bin/* 2>/dev/null || true

echo "Installing widgets"
for d in "$R"/home/.local/src/*/; do
  p=~/.local/src/$(basename "$d")
  case "$(cat "$p/metadata.json" 2>/dev/null)" in
    *Plasma/Wallpaper*) t=Plasma/Wallpaper ;;
    *KWin/Script*) t=KWin/Script ;;
    *) t=Plasma/Applet ;;
  esac
  kpackagetool6 -t "$t" -i "$p" 2>/dev/null || kpackagetool6 -t "$t" -u "$p"
done
TG="--file plasma-org.kde.plasma.desktop-appletsrc --group Containments --group 30 --group Applets --group 36 --group General"
EXTRA=$(kreadconfig6 $TG --key extraItems)
if [ -n "$EXTRA" ]; then
  for it in org.kde.plasma.battery io.github.smiiiles.battpct; do
    case ",$EXTRA," in *",$it,"*) ;; *) EXTRA="$EXTRA,$it" ;; esac
  done
  kwriteconfig6 $TG --key extraItems "$EXTRA"
fi

echo "Fonts, blue folder icons, terminal fetch and music visualizer"
fc-cache -f
python3 ~/.local/bin/bluefolders.py && /usr/libexec/plasma-changeicons Papirus-Dark-Blue || true
for sz in 16x16 22x22 24x24 32x32 48x48 64x64; do
  [ -f "/usr/share/icons/Papirus-Dark/$sz/devices/audio-headphones.svg" ] || continue
  mkdir -p "$HOME/.local/share/icons/hicolor/$sz/status"
  ln -sf "/usr/share/icons/Papirus-Dark/$sz/devices/audio-headphones.svg" "$HOME/.local/share/icons/hicolor/$sz/status/audio-headset-battery.svg"
  ln -sf "/usr/share/icons/Papirus-Dark/$sz/devices/audio-headphones.svg" "$HOME/.local/share/icons/hicolor/$sz/status/audio-headphones-battery.svg"
  if [ -f "/usr/share/icons/Papirus-Dark/$sz/symbolic/devices/audio-headphones-symbolic.svg" ]; then
    ln -sf "/usr/share/icons/Papirus-Dark/$sz/symbolic/devices/audio-headphones-symbolic.svg" "$HOME/.local/share/icons/hicolor/$sz/status/audio-headset-battery-symbolic.svg"
    ln -sf "/usr/share/icons/Papirus-Dark/$sz/symbolic/devices/audio-headphones-symbolic.svg" "$HOME/.local/share/icons/hicolor/$sz/status/audio-headphones-battery-symbolic.svg"
  fi
done
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
kwriteconfig6 --file kdeglobals --group General --key TerminalApplication kitty
kwriteconfig6 --file kdeglobals --group General --key TerminalService kitty.desktop
if [ -s "$R/extras/fetch.sh" ] && ! grep -q '^fetch() {' ~/.bashrc; then
  printf '\n' >> ~/.bashrc
  cat "$R/extras/fetch.sh" >> ~/.bashrc
fi
systemctl --user daemon-reload
systemctl --user enable --now cava-ws.service tray-net-auto.service 2>/dev/null || true
# Starts at the next login, when KDE has read the merged shortcuts
[ "$BRIGHT" = 0 ] || systemctl --user enable brightness-hold.service 2>/dev/null || true

if [ -f "$R/extras/title.c" ] && flatpak info com.spotify.Client > /dev/null 2>&1; then
  echo "Spotify tray name fix"
  mkdir -p ~/.var/app/com.spotify.Client
  gcc -shared -fPIC -O2 -nostdlib -o ~/.var/app/com.spotify.Client/spotify-title.so "$R/extras/title.c"
  flatpak override --user --env=LD_PRELOAD="$HOME/.var/app/com.spotify.Client/spotify-title.so" com.spotify.Client
fi

if [ "$1" = "--sddm" ] && [ -d "$R/sddm/sddm-astronaut-theme" ]; then
  echo "SDDM login screen"
  sudo dnf install -y git sddm sddm-wayland-plasma qt6-qtvirtualkeyboard qt6-qtmultimedia qt6-qtsvg
  [ -d /usr/share/sddm/themes/sddm-astronaut-theme ] || { rm -rf /tmp/sddm-astronaut-theme && git clone --depth 1 https://github.com/Keyitdev/sddm-astronaut-theme.git /tmp/sddm-astronaut-theme && sudo cp -a /tmp/sddm-astronaut-theme /usr/share/sddm/themes/ && sudo rm -rf /usr/share/sddm/themes/sddm-astronaut-theme/.git && rm -rf /tmp/sddm-astronaut-theme; }
  sudo cp -a "$R/sddm/sddm-astronaut-theme/." /usr/share/sddm/themes/sddm-astronaut-theme/
  [ -f /usr/share/sddm/themes/sddm-astronaut-theme/Backgrounds/bluenightsky.jpg ] || echo "WARNING: login background missing. Put bluenightsky.jpg in /usr/share/sddm/themes/sddm-astronaut-theme/Backgrounds/ (see README)"
  sudo mkdir -p /etc/sddm.conf.d
  for f in "$R"/sddm/conf/*.conf; do
    [ -f "$f" ] || continue
    if [ "$(basename "$f")" = "sddm.conf" ]; then sudo cp "$f" /etc/sddm.conf; else sudo cp "$f" /etc/sddm.conf.d/; fi
  done
  sudo systemctl disable plasmalogin.service 2>/dev/null || true
  sudo systemctl enable --force sddm.service
fi

kbuildsycoca6 --noincremental 2>/dev/null || true
systemctl --user start plasma-plasmashell.service 2>/dev/null || true
gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure > /dev/null 2>&1 || true
echo "Done. Log out and back in. Overwritten files were saved to $BK"
