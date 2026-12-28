#!/usr/bin/python3
"""Brightness keys: 5% steps, 1% with Shift, repeating while held.

KDE does not repeat shortcuts that launch a command, so this listens for press and release itself.
"""
import os
import subprocess
import time

import dbus
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

APP, TITLE = "brightness-hold", "Brightness keys"
SCRIPT = os.path.expanduser("~/.local/bin/brightness-osd.sh")
DELAY_MS, INTERVAL_MS = 270, 64
# Some laptops repeat the plain keys themselves, as new presses every 32 ms. This skips every other one.
MIN_GAP_S = 0.05
MAX_STEPS = 110  # stops a hold whose release never arrives
SHIFT, BRIGHT_UP, BRIGHT_DOWN = 0x02000000, 0x010000B2, 0x010000B3  # Qt key codes
ACTIONS = {
    "down": ("Decrease Screen Brightness by 1%", "1%-", SHIFT | BRIGHT_DOWN),
    "up": ("Increase Screen Brightness by 1%", "1%+", SHIFT | BRIGHT_UP),
    "down5": ("Decrease Screen Brightness by 5%", "5%-", BRIGHT_DOWN),
    "up5": ("Increase Screen Brightness by 5%", "5%+", BRIGHT_UP),
}

DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
loop = GLib.MainLoop()
timer = 0
steps = 0
last_step = 0.0


def step(arg):
    global steps, last_step
    now = time.monotonic()
    if now - last_step < MIN_GAP_S:
        return
    last_step = now
    steps += 1
    subprocess.Popen([SCRIPT, arg], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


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
# KWin restarted: quit, systemd starts this again and it registers with the new one
bus.watch_name_owner("org.kde.kglobalaccel", lambda owner: owner or loop.quit())
loop.run()
