import QtQuick
import QtTest
import "../modules/launcher/Search.js" as Search
import "../modules/devices/AudioRoutes.js" as AudioRoutes
import "../themes"
import "../services/ActiveWindow.js" as ActiveWindow
import "../modules/dashboard" as Dashboard

TestCase {
    name: "Fieldnote"
    function test_search() {
        verify(Search.score("Kitty Terminal", "kit") > Search.score("Toolkit", "kit"));
        verify(isFinite(Search.score("Fieldnote", "fnt")));
        compare(Search.score("Kitty", "xyz"), -Infinity);
    }
    function test_headphone_port_outside_active_profile() {
        const card = {
            name: "built-in",
            index: 45,
            active_profile: "hdmi",
            profiles: {
                hdmi: {sinks: 1, sources: 1, priority: 10, available: true},
                analog: {sinks: 1, sources: 1, priority: 20, available: true}
            },
            ports: {
                "hdmi-output": {type: "HDMI", availability: "available", profiles: ["hdmi"]},
                "analog-output-headphones": {type: "Headphones", availability: "available", profiles: ["analog"]}
            }
        };
        const sink = {
            name: "hdmi-sink",
            properties: {"device.id": "45"},
            active_port: "hdmi-output",
            ports: [{name: "hdmi-output"}]
        };
        const rows = AudioRoutes.choices({cards: [card], sinks: [sink], info: {default_sink_name: sink.name}}, "output");
        compare(rows.length, 2);
        verify(rows[0].selected);
        compare(rows[1].port, "analog-output-headphones");
        compare(rows[1].profile, "analog");
        verify(rows[1].needsProfile);
        compare(rows[1].glyph, "audio-headphones-symbolic");
    }

    function test_active_window_follows_each_monitor() {
        const first = {toplevels: {values: []}, lastIpcObject: {lastwindow: "0xa1"}};
        const second = {toplevels: {values: []}, lastIpcObject: {lastwindow: "0xb2"}};
        const empty = {toplevels: {values: []}, lastIpcObject: {lastwindow: "0xa1"}};
        const firstWindow = {address: "a1", workspace: first};
        const secondWindow = {address: "b2", workspace: second};
        first.toplevels.values = [firstWindow];
        second.toplevels.values = [secondWindow];

        const laptop = {focused: true, activeWorkspace: first};
        const hdmi = {focused: false, activeWorkspace: second};
        compare(ActiveWindow.forMonitor(laptop, undefined), firstWindow);
        for (let i = 0; i < 20; ++i) {
            laptop.activeWorkspace = empty;
            compare(ActiveWindow.forMonitor(laptop, "a1"), null);
            compare(ActiveWindow.forMonitor(hdmi, ""), secondWindow);
            laptop.activeWorkspace = first;
            compare(ActiveWindow.forMonitor(laptop, "0x000A1"), firstWindow);

            laptop.focused = false;
            hdmi.focused = true;
            hdmi.activeWorkspace = empty;
            compare(ActiveWindow.forMonitor(hdmi, "b2"), null);
            compare(ActiveWindow.forMonitor(laptop, "b2"), firstWindow);
            hdmi.activeWorkspace = second;
            compare(ActiveWindow.forMonitor(hdmi, "b2"), secondWindow);
            hdmi.focused = false;
            laptop.focused = true;
        }

        for (const payload of ["", "0x0", null, "no window"])
            compare(ActiveWindow.forMonitor(laptop, payload), null);

        firstWindow.workspace = second;
        // The address and old membership can survive briefly during a move.
        compare(ActiveWindow.forMonitor(laptop, "a1"), null);
        second.toplevels.values = [secondWindow, firstWindow];
        hdmi.focused = true;
        compare(ActiveWindow.forMonitor(hdmi, "a1"), firstWindow);
        second.toplevels.values = [];
        compare(ActiveWindow.forMonitor(hdmi, "a1"), null);
        compare(ActiveWindow.forMonitor(null, ""), null);
        firstWindow.workspace = first;
        first.monitor = hdmi;
        compare(ActiveWindow.forMonitor(laptop, "a1"), null);
    }

    function test_active_headphone_label_and_microphone() {
        const card = {
            index: 430, name: "builtin", properties: {"object.id":"43"},
            ports: {headphones: {type:"Headphones", description:"Wired headphones"}}
        };
        const sink = {
            name: "analog", description: "Built-in audio", active_port: "headphones",
            properties: {"device.id":"43"}
        };
        const monitor = {name: "analog.monitor", monitor_source: "analog"};
        const mic = {name: "usb-mic", description: "Fifine USB", monitor_source: null};
        const snapshot = {cards: [card], sinks: [sink], sources: [monitor, mic],
            info: {default_sink_name: "analog", default_source_name: "usb-mic"}};
        const outputs = AudioRoutes.choices(snapshot, "output");
        compare(outputs.length, 1);
        compare(outputs[0].label, "Wired headphones");
        compare(outputs[0].glyph, "audio-headphones-symbolic");
        const inputs = AudioRoutes.choices(snapshot, "input");
        compare(inputs.length, 1);
        compare(inputs[0].name, "usb-mic");
        verify(inputs[0].selected);
    }

    function test_themes() {
        compare(Theme.names.length, 5);
        const initial = String(Theme.ground);
        for (let i = 1; i < Theme.names.length; i++) {
            Theme.index = i;
            verify(String(Theme.ground) !== initial);
        }
        Theme.reducedMotion = true;
        compare(Theme.duration, 0);
        Theme.importChroma('{"background": "invalid"}');
        compare(Theme.chromaPalette, null);
        Theme.index = 0;
        Theme.reducedMotion = false;
    }
    function test_calendar_navigation() {
        calendar.month = new Date(2026, 11, 1);
        calendar.step(1);
        compare(calendar.month.getMonth(), 0);
        compare(calendar.month.getFullYear(), 2027);
        calendar.step(-1);
        compare(calendar.month.getMonth(), 11);
    }
    Dashboard.Calendar { id: calendar; width: 330; height: 205 }
}
