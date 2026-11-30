pragma Singleton
import QtQuick

QtObject {
    readonly property var names: ["Field Notes", "Foggy Morning", "Evergreen", "Roadside Night", "Old Paper"]
    readonly property var palettes: [
        ["#141310", "#211f1b", "#302c25", "#38342c", "#ded6c4", "#aca496", "#a2ad88", "#b39a78", "#c58f7a"],
        ["#1b2225", "#242d31", "#303d43", "#435158", "#dce4e5", "#aabbbf", "#a2bcac", "#c7aa91", "#d39b91"],
        ["#131b16", "#1d2820", "#2b382d", "#3d4d3f", "#dbe1ce", "#a6b4a3", "#a8bd89", "#c5ac88", "#ce9787"],
        ["#15151c", "#20202c", "#292b3b", "#414255", "#ded9e7", "#aaa7bd", "#9fb5a2", "#c6a084", "#d28f91"],
        ["#e8dfc9", "#f3ead7", "#e1d5bb", "#b3a588", "#302c24", "#5a5246", "#445739", "#765336", "#903f34"]
    ]
    readonly property var chromaKeys: ["background", "surface", "surface_alt", "border", "foreground", "muted", "primary", "secondary", "error"]
    property var chromaPalette: null
    property int index: 0
    property bool reducedMotion: false
    readonly property var palette: chromaPalette ?? palettes[index] ?? palettes[0]
    function importChroma(json) {
        try {
            const colors = JSON.parse(json);
            const candidate = chromaKeys.map(key => colors[key]);
            chromaPalette = candidate.every(value => typeof value === "string" && /^#[a-f0-9]{6}$/i.test(value))
                ? candidate : null;
        } catch (_) { chromaPalette = null; }
    }
    readonly property color ground: palette[0]
    readonly property color surface: palette[1]
    readonly property color raised: palette[2]
    readonly property color border: palette[3]
    readonly property color ink: palette[4]
    readonly property color secondary: palette[5]
    readonly property color moss: palette[6]
    readonly property color copper: palette[7]
    readonly property color error: palette[8]
    readonly property int radius: 8
    readonly property int gap: 8
    readonly property int duration: reducedMotion ? 0 : 130
    readonly property string prose: "IBM Plex Sans"
    readonly property string mono: "JetBrains Mono"
    readonly property string serif: "FreeSerif"
}
