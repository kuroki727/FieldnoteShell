"""Publish the visible XDG application catalog when GIO detects a change."""

import json
import os

# Some sessions do not add the Flatpak exports to XDG_DATA_DIRS.
data_home = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
data_dirs = os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share"
exports = [os.path.join(data_home, "flatpak/exports/share"), "/var/lib/flatpak/exports/share"]
os.environ["XDG_DATA_DIRS"] = ":".join(dict.fromkeys([*data_dirs.split(":"), *exports]))

from gi.repository import Gio, GLib


def catalog():
    apps = {}
    for entry in Gio.AppInfo.get_all():
        if not entry.should_show():
            continue
        desktop_id = entry.get_id()
        name = entry.get_name()
        apps.setdefault(desktop_id, {
            # Preserve the IDs used by the existing Quickshell favorites and history.
            "id": desktop_id.removesuffix(".desktop"),
            "name": name,
            "genericName": entry.get_generic_name() or "",
            "comment": entry.get_description() or "",
            "keywords": entry.get_keywords(),
            "icon": entry.get_string("Icon") or "",
            "filename": entry.get_filename(),
            "terminal": entry.get_boolean("Terminal"),
            "exec": entry.get_string("Exec") or "",
            "directory": entry.get_string("Path") or "",
        })
    return list(apps.values())


def publish(*_args):
    print(json.dumps(catalog(), ensure_ascii=True), flush=True)


if __name__ == "__main__":
    monitor = Gio.AppInfoMonitor.get()
    monitor.connect("changed", publish)
    publish()
    GLib.MainLoop().run()
