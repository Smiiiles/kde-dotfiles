#!/usr/bin/env python3
import dbus
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

ITEM = "org.kde.plasma.networkmanagement"
NM_BUS = "org.freedesktop.NetworkManager"
NM_PATH = "/org/freedesktop/NetworkManager"
NM_AC_IFACE = "org.freedesktop.NetworkManager.Connection.Active"
PROPS_IFACE = "org.freedesktop.DBus.Properties"
PLASMA_BUS = "org.kde.plasmashell"

JS = """
var item = "%s";
var hide = %s;
var ps = panels();
var trays = 0;
function parse(v) {
  return String(v || "").split(",").filter(function(x) { return x.length > 0; });
}
for (var i = 0; i < ps.length; i++) {
  var ws = ps[i].widgets("org.kde.plasma.systemtray");
  for (var j = 0; j < ws.length; j++) {
    trays++;
    ws[j].currentConfigGroup = ["General"];
    var shown = parse(ws[j].readConfig("shownItems", ""));
    var hidden = parse(ws[j].readConfig("hiddenItems", ""));
    var ns = shown.filter(function(x) { return x !== item; });
    var nh = hidden.filter(function(x) { return x !== item; });
    if (hide) nh.push(item); else ns.push(item);
    if (ns.join(",") !== shown.join(",")) ws[j].writeConfig("shownItems", ns);
    if (nh.join(",") !== hidden.join(",")) ws[j].writeConfig("hiddenItems", nh);
  }
}
print(trays);
"""


def ethernet_connected(sys_bus):
    try:
        nm = sys_bus.get_object(NM_BUS, NM_PATH)
        conns = dbus.Interface(nm, PROPS_IFACE).Get(NM_BUS, "ActiveConnections")
    except dbus.DBusException:
        return False
    for path in conns:
        try:
            props = dbus.Interface(sys_bus.get_object(NM_BUS, path), PROPS_IFACE)
            if str(props.Get(NM_AC_IFACE, "Type")) == "802-3-ethernet" and int(props.Get(NM_AC_IFACE, "State")) == 2:
                return True
        except dbus.DBusException:
            continue
    return False


def apply_state(sess_bus, hide):
    try:
        ps = sess_bus.get_object(PLASMA_BUS, "/PlasmaShell")
        out = str(dbus.Interface(ps, "org.kde.PlasmaShell").evaluateScript(JS % (ITEM, "true" if hide else "false"))).strip()
        return out.isdigit() and int(out) > 0
    except dbus.DBusException:
        return False


def main():
    DBusGMainLoop(set_as_default=True)
    sys_bus = dbus.SystemBus()
    sess_bus = dbus.SessionBus()

    state = {"applied": None, "timer": 0, "retries": 0}

    def run_sync(force=False):
        state["timer"] = 0
        want = ethernet_connected(sys_bus)
        if not force and state["applied"] is want:
            state["retries"] = 0
            return False
        if apply_state(sess_bus, want):
            state["applied"] = want
            state["retries"] = 0
            return False
        if state["retries"] < 10:
            state["retries"] += 1
            state["timer"] = GLib.timeout_add(1000, run_sync, True)
        return False

    def schedule(delay_ms=200, force=False):
        if state["timer"]:
            GLib.source_remove(state["timer"])
            state["timer"] = 0
        state["retries"] = 0
        state["timer"] = GLib.timeout_add(delay_ms, run_sync, force)

    sys_bus.add_signal_receiver(
        lambda *_: schedule(),
        signal_name="PropertiesChanged",
        dbus_interface=PROPS_IFACE,
        path=NM_PATH,
    )
    sys_bus.add_signal_receiver(
        lambda *_: schedule(),
        signal_name="StateChanged",
        dbus_interface=NM_AC_IFACE,
    )
    sess_bus.add_signal_receiver(
        lambda _name, _old, new: schedule(1500, True) if new else None,
        signal_name="NameOwnerChanged",
        dbus_interface="org.freedesktop.DBus",
        arg0=PLASMA_BUS,
    )

    schedule(0, True)
    GLib.MainLoop().run()


if __name__ == "__main__":
    main()
