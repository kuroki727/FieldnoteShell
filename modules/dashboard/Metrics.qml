import QtQuick
import Quickshell.Io
import "../../components" as C
import "../../themes"

C.Label {
    id: metrics
    property string cpuUsage: "—"
    property var previous: null
    readonly property var memory: /MemTotal:\s+(\d+)[\s\S]*?MemAvailable:\s+(\d+)/.exec(mem.text())
    readonly property string ram: memory ? ((Number(memory[1]) - Number(memory[2])) / 1048576).toFixed(1) + " GiB" : "—"
    readonly property int celsius: Number(sensor.text().trim()) / 1000
    text: "CPU " + cpuUsage + "   RAM " + ram + "   TEMP " + (celsius > 0 ? celsius + " °C" : "—")
    font.family: Theme.mono
    font.pixelSize: 12
    color: Theme.secondary
    FileView {
        id: cpu
        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const ticks = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            if (ticks.length < 8) return;
            const total = ticks.reduce((a, b) => a + b, 0);
            const idle = ticks[3] + ticks[4];
            if (metrics.previous && total > metrics.previous.total)
                metrics.cpuUsage = Math.round(100 * (1 - (idle - metrics.previous.idle) / (total - metrics.previous.total))) + "%";
            metrics.previous = {total, idle};
        }
    }
    FileView { id: mem; path: "/proc/meminfo"; printErrors: false }
    FileView { id: sensor; path: "/sys/class/thermal/thermal_zone0/temp"; printErrors: false }
    Timer {
        running: true
        repeat: true
        interval: 2500
        onTriggered: { cpu.reload(); mem.reload(); sensor.reload(); }
    }
}
