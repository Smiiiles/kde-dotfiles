#!/usr/bin/python3
"""Brightness keys: 5% steps, 1% with Shift, repeating while held.

KDE does not repeat shortcuts that launch a command, so this listens for press and release itself.
It sets KDE's own brightness. Writing to the backlight directly leaves KDE with an old value, which it
puts back after an app has used HDR. At 0%, KWin stops at backlight level 1, so this drops sysfs to 0
via logind once KWin's fade settles; raising brightness above 0% lets KWin turn the panel back on.
"""
import os
import time

import dbus
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

APP, TITLE = "brightness-hold", "Brightness keys"
SB = "org.kde.ScreenBrightness"
BL_DIR = "/sys/class/backlight"
DELAY_MS, INTERVAL_MS = 270, 64
OFF_POLL_MS, OFF_FALLBACK_TICK, OFF_MAX_TICKS, OFF_CONFIRM_HITS = 50, 8, 30, 3
# Some laptops repeat the plain keys themselves, as new presses every 32 ms. This skips every other one.
MIN_GAP_S = 0.05
MAX_STEPS = 110  # stops a hold whose release never arrives
SHIFT, BRIGHT_UP, BRIGHT_DOWN = 0x02000000, 0x010000B2, 0x010000B3  # Qt key codes
ACTIONS = {
    "down": ("Decrease Screen Brightness by 1%", -1, SHIFT | BRIGHT_DOWN),
    "up": ("Increase Screen Brightness by 1%", 1, SHIFT | BRIGHT_UP),
    "down5": ("Decrease Screen Brightness by 5%", -5, BRIGHT_DOWN),
    "up5": ("Increase Screen Brightness by 5%", 5, BRIGHT_UP),
}

DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
sysbus = dbus.SystemBus()
loop = GLib.MainLoop()
timer = 0
steps = 0
last_step = 0.0
off_timer = 0
off_ticks = 0
off_zero_hits = 0


def backlight_dev():
    try:
        names = sorted(os.listdir(BL_DIR))
    except OSError:
        return None
    return names[0] if names else None


def read_backlight(dev):
    try:
        with open(f"{BL_DIR}/{dev}/brightness") as f:
            return int(f.read())
    except (OSError, ValueError):
        return None


def set_backlight_zero(dev):
    try:
        session = sysbus.get_object("org.freedesktop.login1", "/org/freedesktop/login1/session/auto", introspect=False)
        session.SetBrightness("backlight", dev, dbus.UInt32(0), dbus_interface="org.freedesktop.login1.Session")
    except dbus.DBusException:
        pass


def internal_brightness():
    try:
        root = bus.get_object(SB, "/org/kde/ScreenBrightness", introspect=False)
        vals = []
        for name in root.Get(SB, "DisplaysDBusNames", dbus_interface=dbus.PROPERTIES_IFACE):
            display = bus.get_object(SB, f"/org/kde/ScreenBrightness/{name}", introspect=False)
            info = display.GetAll(f"{SB}.Display", dbus_interface=dbus.PROPERTIES_IFACE)
            if info["IsInternal"]:
                vals.append(int(info["Brightness"]))
        return min(vals) if vals else None
    except dbus.DBusException:
        return None


def cancel_off():
    global off_timer
    if off_timer:
        GLib.source_remove(off_timer)
        off_timer = 0


def poll_off():
    global off_timer, off_ticks, off_zero_hits
    level = internal_brightness()
    dev = backlight_dev()
    cur = read_backlight(dev) if dev else None
    if level is None or level > 0 or cur is None:
        off_timer = 0
        return False
    if cur == 0:
        off_zero_hits += 1
        if off_zero_hits >= OFF_CONFIRM_HITS:
            off_timer = 0
            return False
        return True
    off_zero_hits = 0
    off_ticks += 1
    # Wait for KWin's fade to reach its floor (usually 1) before cutting to 0 so it doesn't overwrite us
    if cur <= 1 or off_ticks >= OFF_FALLBACK_TICK:
        set_backlight_zero(dev)
    if off_ticks >= OFF_MAX_TICKS:
        off_timer = 0
        return False
    return True


def schedule_off():
    global off_timer, off_ticks, off_zero_hits
    if off_timer or not backlight_dev():
        return
    off_ticks = 0
    off_zero_hits = 0
    off_timer = GLib.timeout_add(OFF_POLL_MS, poll_off)


def on_brightness_changed(name, value, *_):
    try:
        display = bus.get_object(SB, f"/org/kde/ScreenBrightness/{name}", introspect=False)
        if not display.Get(f"{SB}.Display", "IsInternal", dbus_interface=dbus.PROPERTIES_IFACE):
            return
    except dbus.DBusException:
        return
    if int(value) == 0:
        schedule_off()
    else:
        cancel_off()


def change(percent):
    root = bus.get_object(SB, "/org/kde/ScreenBrightness", introspect=False)
    for name in root.Get(SB, "DisplaysDBusNames", dbus_interface=dbus.PROPERTIES_IFACE):
        display = bus.get_object(SB, f"/org/kde/ScreenBrightness/{name}", introspect=False)
        info = display.GetAll(f"{SB}.Display", dbus_interface=dbus.PROPERTIES_IFACE)
        if info["IsInternal"]:
            cur = int(info["Brightness"])
            top = int(info["MaxBrightness"])
            value = max(0, min(top, cur + top * percent // 100))
            if value > 0:
                cancel_off()
            elif cur == 0:
                schedule_off()
                continue
            display.SetBrightness(dbus.Int32(value), dbus.UInt32(0), dbus_interface=f"{SB}.Display")
            if value == 0:
                schedule_off()


def step(arg):
    global steps, last_step
    now = time.monotonic()
    gap = now - last_step
    if gap < MIN_GAP_S:
        return
    # Follow the rhythm, not the moment this ran, so one late step doesn't make the next one get skipped
    last_step = last_step + INTERVAL_MS / 1000 if gap < 0.1 else now
    steps += 1
    change(arg)


def stop(*_):
    global timer
    if timer:
        GLib.source_remove(timer)
        timer = 0


def repeat(arg):
    global timer
    if steps >= MAX_STEPS:
        timer = 0
        return False
    step(arg)
    return True


def first_repeat(arg):
    global timer
    timer = GLib.timeout_add(INTERVAL_MS, repeat, arg)
    step(arg)
    return False


def pressed(_component, action, _time):
    global timer, steps
    if action not in ACTIONS:
        return
    stop()
    steps = 0
    arg = ACTIONS[action][1]
    timer = GLib.timeout_add(DELAY_MS, first_repeat, arg)
    step(arg)


def keys(*codes):
    return dbus.Array(
        [dbus.Struct([dbus.Array([c, 0, 0, 0], signature="i")], signature="ai") for c in codes], signature="(ai)"
    )


accel = dbus.Interface(bus.get_object("org.kde.kglobalaccel", "/kglobalaccel"), "org.kde.KGlobalAccel")
for name, (text, _, key) in ACTIONS.items():
    action = [APP, name, TITLE, text]
    accel.doRegister(action)
    accel.setShortcutKeys(action, keys(key), dbus.UInt32(8))  # the default
    accel.setShortcutKeys(action, keys(key), dbus.UInt32(2))  # active, a saved shortcut wins

component = bus.get_object("org.kde.kglobalaccel", accel.getComponent(APP))
component.connect_to_signal("globalShortcutPressed", pressed, "org.kde.kglobalaccel.Component")
component.connect_to_signal("globalShortcutReleased", stop, "org.kde.kglobalaccel.Component")
bus.add_signal_receiver(
    on_brightness_changed, signal_name="BrightnessChanged", dbus_interface=SB, path="/org/kde/ScreenBrightness"
)
# KWin restarted: quit, systemd starts this again and it registers with the new one
bus.watch_name_owner("org.kde.kglobalaccel", lambda owner: owner or loop.quit())
loop.run()
