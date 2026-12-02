.pragma library

// The installed Adwaita files also work with Qt platforms that have no icon theme search paths.
const directories = {
    actions: [
        "edit-copy", "object-select",
        "system-log-out", "system-reboot", "system-search",
        "system-shutdown",
    ],
    categories: [
        "preferences-system",
    ],
    devices: [
        "ac-adapter", "audio-headphones", "audio-input-microphone",
        "audio-speakers", "battery", "network-wired",
        "network-wireless", "video-display",
    ],
    legacy: [
        "accessories-calculator", "preferences-desktop-keyboard", "preferences-system-notifications",
    ],
    mimetypes: [
        "image-x-generic",
    ],
    status: [
        "audio-volume-high", "audio-volume-muted", "bluetooth-active",
        "bluetooth-disabled", "dialog-information", "display-brightness",
        "microphone-sensitivity-muted", "network-wired-acquiring", "network-wired-disconnected",
        "network-wireless-acquiring", "network-wireless-connected", "network-wireless-disabled",
        "network-wireless-offline", "night-light", "notifications-disabled",
        "power-profile-balanced", "power-profile-performance", "power-profile-power-saver",
        "starred", "system-lock-screen", "weather-clear-night",
    ],
};

const symbolicPaths = {};
for (const directory of Object.keys(directories)) {
    for (const stem of directories[directory]) {
        const name = stem + "-symbolic";
        symbolicPaths[name] = "file:///usr/share/icons/Adwaita/symbolic/" + directory + "/" + name + ".svg";
    }
}

function path(name) {
    return symbolicPaths[name] || "";
}
