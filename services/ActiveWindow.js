.pragma library

function address(value) {
    const hex = String(value ?? "").trim().toLowerCase().replace(/^0x/, "").replace(/^0+/, "");
    return /^[0-9a-f]+$/.test(hex) ? hex : "";
}

function forMonitor(monitor, focusedAddress) {
    const workspace = monitor?.activeWorkspace;
    if (!workspace || (workspace.monitor && workspace.monitor !== monitor)) return null;

    // An empty focus event is authoritative on the focused output.
    const wanted = address(monitor.focused && focusedAddress !== undefined
        ? focusedAddress : workspace.lastIpcObject?.lastwindow);
    if (!wanted) return null;

    return workspace.toplevels.values.find(window =>
        window?.workspace === workspace && address(window.address) === wanted) ?? null;
}
