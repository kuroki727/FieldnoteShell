pragma Singleton
import QtQuick

QtObject {
    readonly property var names: ["Field Notes", "Foggy Morning", "Evergreen", "Roadside Night", "Old Paper"]
    readonly property var palettes: [
        ["#191916", "#24241f", "#2c2d26", "#36382f", "#e1d9c8", "#ada797", "#929b7c", "#b29a77", "#c58f7a"],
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
    id: theme
    property var semantic: null
    property int themeDuration: 0
    property var transitionFrom: ({})
    property var transitionTo: ({})
    property real blend: 1
    readonly property bool transitioning: blend < 1

    function mapped() {
        const p = palette;
        return semantic ?? ({
            background: p[0], surface: p[1], surfaceElevated: p[2], border: p[3],
            borderSubtle: Qt.tint(p[3], Qt.rgba(Qt.color(p[4]).r, Qt.color(p[4]).g, Qt.color(p[4]).b, 0.16)),
            foreground: p[4], foregroundSecondary: p[5], accent: p[6], accentSecondary: p[7],
            error: p[8], surfaceHover: p[2], surfacePressed: p[3],
            selection: Qt.tint(p[1], Qt.rgba(Qt.color(p[6]).r, Qt.color(p[6]).g, Qt.color(p[6]).b, 0.17)),
            selectionForeground: p[4],
            accentForeground: p[0], workspaceActive: p[6], workspaceInactive: p[4],
            notificationUnread: p[6], slider: p[6], progress: p[6],
            lockForeground: "#f4eddf", lockWarning: "#efb29a", lockError: "#efb29a", lockBorder: "#b5b79a", scrim: "#141310"
        });
    }

    function token(key) {
        const target = transitionTo[key] ?? Qt.color(mapped()[key]);
        const from = transitionFrom[key];
        if (!from || blend === 1 || from === target) return Qt.color(target);
        return Qt.rgba(from.r + (target.r - from.r) * blend,
            from.g + (target.g - from.g) * blend, from.b + (target.b - from.b) * blend, 1);
    }

    function updateColors() {
        const next = mapped();
        const from = {};
        const to = {};
        for (const key of Object.keys(next)) {
            to[key] = Qt.color(next[key]);
            from[key] = transitionTo[key] ? token(key) : to[key];
        }
        change.stop();
        transitionFrom = from;
        transitionTo = to;
        if (reducedMotion || themeDuration === 0) {
            blend = 1;
        } else {
            blend = 0;
            change.start();
        }
    }

    onSemanticChanged: updateColors()
    onPaletteChanged: updateColors()
    Component.onCompleted: updateColors()
    property NumberAnimation change: NumberAnimation {
        target: theme
        property: "blend"
        to: 1
        duration: theme.themeDuration
        easing.type: Easing.InOutCubic
    }

    readonly property color ground: token("background")
    readonly property color surface: token("surface")
    readonly property color raised: token("surfaceElevated")
    readonly property color border: token("border")
    readonly property color ink: token("foreground")
    readonly property color secondary: token("foregroundSecondary")
    readonly property color moss: token("accent")
    readonly property color copper: token("accentSecondary")
    readonly property color error: token("error")
    readonly property color accentForeground: token("accentForeground")
    readonly property color selectionForeground: token("selectionForeground")
    readonly property color workspaceActive: token("workspaceActive")
    readonly property color workspaceInactive: token("workspaceInactive")
    readonly property color notificationUnread: token("notificationUnread")
    readonly property color slider: token("slider")
    readonly property color progress: token("progress")
    readonly property color lockForeground: token("lockForeground")
    readonly property color lockWarning: token("lockWarning")
    readonly property color lockError: token("lockError")
    readonly property color lockBorder: token("lockBorder")
    readonly property color scrim: token("scrim")
    readonly property color panelBorder: token("borderSubtle")
    readonly property color activeSurface: token("selection")
    readonly property int radius: 5
    readonly property int stroke: 1
    readonly property int gapSmall: 5
    readonly property int gap: 8
    readonly property int inset: 12
    readonly property int insetLarge: 24
    readonly property int iconSize: 16
    readonly property real disabledOpacity: 0.45
    readonly property real lockShadeOpacity: 0.55
    readonly property color hoverSurface: token("surfaceHover")
    readonly property color pressedSurface: token("surfacePressed")
    readonly property int duration: reducedMotion ? 0 : 100
    readonly property int enterDuration: reducedMotion ? 0 : 160
    readonly property int exitDuration: reducedMotion ? 0 : 120
    readonly property int lockEnterDuration: reducedMotion ? 0 : 280
    readonly property int enterEasing: Easing.OutCubic
    readonly property int exitEasing: Easing.InQuad
    property string registeredInterfaceFont: ""
    readonly property string interfaceFamily: "Adwaita Mono"
    readonly property string prose: Qt.fontFamilies().includes(interfaceFamily)
        ? interfaceFamily : registeredInterfaceFont || "monospace"
    readonly property string mono: prose
    readonly property string clockFamily: prose

    readonly property int barSize: 13
    readonly property int headingSize: 18
    readonly property int menuHeadingSize: 16
    readonly property int bodySize: 14
    readonly property int buttonSize: 13
    readonly property int secondarySize: 12
    readonly property int captionSize: 11
    readonly property int numericSize: 30
    readonly property int lockClockSize: 88
    readonly property int lockClockCompactSize: 76
    readonly property int regularWeight: Font.Normal
    readonly property int mediumWeight: Font.Bold
    readonly property int headingWeight: Font.Bold
    readonly property int clockWeight: Font.Normal
    readonly property real bodyLeading: 1.16
    readonly property real compactLeading: 1.0
}
