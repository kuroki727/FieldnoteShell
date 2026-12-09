pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.ManagedPopup {
    id: page
    timed: false
    readonly property var output: screen
    implicitWidth: Math.min(620, (output?.width ?? 640) - 24)
    implicitHeight: Math.min(610, (output?.height ?? 720) - 80)
    property var draft: (Object.assign({}, Services.ThemeService.settings))
    property bool dirty: false
    property string applyingAction: ""
    property int tab: 0
    onTabChanged: {
        appearanceScroll.cancelFlick();
        appearanceScroll.contentY = 0;
    }

    function focusTab(index) {
        tab = (index + tabButtons.count) % tabButtons.count;
        tabButtons.itemAt(tab)?.forceActiveFocus();
    }

    function edit(key, value) {
        draft = Object.assign({}, draft, {[key]: value});
        dirty = true;
    }

    Component.onCompleted: {
        Services.ThemeService.loadCatalog();
        Services.ThemeService.checkBtop();
        Services.ThemeService.checkNeovim();
        Services.ThemeService.checkObsidian();
        Services.ThemeService.checkTelegram();
    }
    Connections {
        target: Services.ThemeService
        function onSettingsChanged() {
            if (!page.dirty) page.draft = Object.assign({}, Services.ThemeService.settings);
        }
        function onOperationFinished(action, ok) {
            if (page.applyingAction !== action) return;
            page.applyingAction = "";
            if (ok) {
                page.draft = Object.assign({}, Services.ThemeService.settings);
                page.dirty = false;
            }
        }
    }

    component Section: C.Label {
        font.pixelSize: Theme.menuHeadingSize
        font.weight: Theme.headingWeight
        Layout.topMargin: 4
        Layout.fillWidth: true
        wrapMode: Text.Wrap
    }

    component Toggle: C.Action {
        required property string setting
        required property string title
        selected: page.draft[setting]
        text: title + (selected ? qsTr(" · On") : qsTr(" · Off"))
        property var activate: () => page.edit(setting, !selected)
        onClicked: activate()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.inset
        Keys.onEscapePressed: page.closePopup()

        RowLayout {
            C.Label {
                Layout.fillWidth: true
                text: qsTr("Appearance")
                font.pixelSize: Theme.headingSize
                font.weight: Theme.headingWeight
            }
            C.Action { text: qsTr("Close"); onClicked: page.closePopup() }
        }

        Flow {
            id: tabs
            Layout.fillWidth: true
            spacing: 4
            Repeater {
                id: tabButtons
                model: [qsTr("Theme"), qsTr("Integrations"), qsTr("Advanced")]
                C.Action {
                    required property int index
                    required property string modelData
                    text: modelData
                    selected: page.tab === index
                    Accessible.role: Accessible.PageTab
                    onClicked: page.tab = index
                    Keys.onLeftPressed: page.focusTab(index - 1)
                    Keys.onRightPressed: page.focusTab(index + 1)
                }
            }
        }
        C.Divider {}

        Flickable {
            id: appearanceScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: form.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {}
            ColumnLayout {
                id: form
                width: appearanceScroll.width - 12
                spacing: 7

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.tab === 0
                    spacing: 8
                    Section { text: qsTr("Theme mode") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 5
                        Repeater {
                            model: [["dynamic", "Dynamic"], ["preset", "Preset"], ["hybrid", "Hybrid"], ["custom", "Custom"]]
                            C.Action {
                                required property var modelData
                                text: modelData[1]
                                selected: page.draft.mode === modelData[0]
                                onClicked: page.edit("mode", modelData[0])
                            }
                        }
                    }

                    Section { text: qsTr("Palette style") }
                    Flow {
                        Layout.fillWidth: true
                        enabled: ["dynamic", "hybrid"].includes(page.draft.mode)
                        spacing: 5
                        Repeater {
                            model: [["field-notes", "Field Notes"], ["natural", "Natural"], ["muted", "Muted"],
                                ["vibrant", "Vibrant"], ["monochrome", "Monochrome"], ["deep-dark", "Deep Dark"]]
                            C.Action {
                                required property var modelData
                                text: modelData[1]
                                selected: page.draft.style === modelData[0]
                                onClicked: page.edit("style", modelData[0])
                            }
                        }
                    }

                    Section { text: qsTr("Theme presets") }
                    Flow {
                        id: presets
                        Layout.fillWidth: true
                        spacing: 4
                        readonly property int columns: Math.max(1, Math.min(3, Math.floor(width / 156)))
                        readonly property int cardWidth: Math.max(1, Math.floor((width - (columns - 1) * spacing) / columns))
                        Repeater {
                            model: Object.keys(Services.ThemeService.catalog).map(key => [key, Services.ThemeService.catalog[key]])
                            Rectangle {
                                id: card
                                required property var modelData
                                width: presets.cardWidth
                                height: 45
                                radius: Theme.radius
                                color: trigger.hovered ? Theme.hoverSurface : Theme.raised
                                border.color: page.draft.preset === modelData[0] ? Theme.moss : Theme.panelBorder
                                C.Action {
                                    id: trigger
                                    anchors.fill: parent
                                    text: card.modelData[1].name
                                    selected: Services.ThemeService.settings.preset === card.modelData[0]
                                        && ["preset", "hybrid"].includes(Services.ThemeService.settings.mode)
                                    topPadding: 1
                                    bottomPadding: 13
                                    onClicked: {
                                        page.edit("preset", card.modelData[0]);
                                        if (page.draft.mode !== "hybrid") page.edit("mode", "preset");
                                    }
                                }
                                Row {
                                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 }
                                    spacing: 3
                                    Repeater {
                                        model: ["background", "surface", "foreground", "accent", "accentSecondary"]
                                        Rectangle {
                                            required property string modelData
                                            width: 14; height: 8; radius: 2
                                            color: card.modelData[1].colors[modelData]
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Section { text: qsTr("Color controls") }
                    Repeater {
                        model: [["saturation", "Accent saturation"], ["warmth", "Warmth"], ["brightness", "Surface brightness"],
                            ["contrast", "Contrast"], ["intensity", "Accent intensity"]]
                        RowLayout {
                            id: sliderRow
                            required property var modelData
                            Layout.fillWidth: true
                            enabled: modelData[0] === "contrast"
                                || (modelData[0] === "brightness" ? page.draft.mode === "dynamic"
                                    : ["dynamic", "hybrid"].includes(page.draft.mode))
                            opacity: enabled ? 1 : Theme.disabledOpacity
                            C.Label { text: sliderRow.modelData[1]; Layout.preferredWidth: Math.min(160, appearanceScroll.width * 0.4); wrapMode: Text.Wrap }
                            C.Level {
                                id: slider
                                Layout.fillWidth: true
                                Accessible.name: sliderRow.modelData[1]
                                from: 0; to: 100; stepSize: 1
                                value: page.draft[sliderRow.modelData[0]]
                                onMoved: page.edit(sliderRow.modelData[0], Math.round(value))
                            }
                            C.Label { text: Math.round(slider.value); Layout.preferredWidth: 30 }
                        }
                    }

                    Section { visible: page.draft.mode === "custom"; text: qsTr("Custom colors") }
                    Flow {
                        Layout.fillWidth: true
                        visible: page.draft.mode === "custom"
                        spacing: 5
                        Repeater {
                            model: ["Background", "Surface", "Text", "Accent"]
                            Column {
                                id: custom
                                required property string modelData
                                required property int index
                                spacing: 3
                                C.Label { text: custom.modelData }
                                Row {
                                    spacing: 5
                                    Rectangle {
                                        width: 16; height: 26; radius: 3
                                        color: page.draft.custom[custom.index]
                                        border.color: Theme.panelBorder
                                    }
                                    C.Field {
                                        width: 92
                                        height: 26
                                        topPadding: 4
                                        bottomPadding: 4
                                        Accessible.name: custom.modelData
                                        validator: RegularExpressionValidator { regularExpression: /#[a-fA-F0-9]{6}/ }
                                        text: page.draft.custom[custom.index]
                                        onEditingFinished: {
                                            if (!acceptableInput) { text = page.draft.custom[custom.index]; return; }
                                            const colors = page.draft.custom.slice();
                                            colors[custom.index] = text;
                                            page.edit("custom", colors);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.tab === 1
                    spacing: 4
                    Section { text: qsTr("Desktop") }
                    C.Label { text: qsTr("Fieldnote Shell · Always on"); color: Qt.tint(Theme.secondary, Qt.alpha(Theme.ink, 0.25)) }
                    Repeater {
                        model: [
                            ["Hyprland", "hyprland", "preferences-desktop-display-symbolic"],
                            ["Hyprlock", "lock", "system-lock-screen-symbolic"],
                            ["Kitty", "terminal", "utilities-terminal-symbolic"],
                            ["GTK", "gtk", "preferences-desktop-theme-symbolic"],
                            ["Fuzzel", "fuzzel", "system-search-symbolic"]
                        ]
                        IntegrationRow {
                            required property var modelData
                            title: modelData[0]
                            symbolic: true
                            iconSource: Quickshell.iconPath(modelData[2], "application-x-executable")
                            selected: page.draft[modelData[1]]
                            onClicked: page.edit(modelData[1], !selected)
                        }
                    }
                    C.Divider {}
                    Section { text: qsTr("Applications") }
                    IntegrationRow {
                        title: "btop"
                        iconSource: Quickshell.iconPath("btop", "utilities-system-monitor-symbolic")
                        available: Services.ThemeService.btopAvailable
                        selected: Services.ThemeService.settings.btop
                        enabled: available && !Services.ThemeService.busy
                        onClicked: Services.ThemeService.syncBtop(!selected)
                    }
                    IntegrationRow {
                        title: "Neovim"
                        iconSource: Quickshell.iconPath("nvim", "accessories-text-editor-symbolic")
                        available: Services.ThemeService.neovimAvailable
                        selected: Services.ThemeService.settings.neovim
                        enabled: (available || selected) && !Services.ThemeService.busy
                        ToolTip.text: Services.ThemeService.neovimUnavailableReason
                        ToolTip.visible: hovered && !available && ToolTip.text !== ""
                        onClicked: Services.ThemeService.syncNeovim(!selected)
                    }
                    IntegrationRow {
                        title: "Obsidian"
                        iconSource: Quickshell.iconPath("obsidian", "accessories-notes-symbolic")
                        available: Services.ThemeService.obsidianAvailable
                        selected: Services.ThemeService.settings.obsidian
                        enabled: available && !Services.ThemeService.busy
                        ToolTip.text: Services.ThemeService.obsidianUnavailableReason
                        ToolTip.visible: hovered && !available && ToolTip.text !== ""
                        onClicked: Services.ThemeService.syncObsidian(!selected)
                    }
                    TelegramIntegration {
                        Layout.fillWidth: true
                        iconSource: Quickshell.iconPath("org.telegram.desktop", "mail-send-symbolic")
                        available: Services.ThemeService.telegramAvailable
                        busy: Services.ThemeService.busy
                        selected: Services.ThemeService.settings.telegram
                        wallpaperSelected: Services.ThemeService.settings.telegramWallpaper
                        unavailableReason: Services.ThemeService.telegramUnavailableReason
                        onToggleRequested: enabled => Services.ThemeService.syncTelegram(enabled)
                        onWallpaperToggleRequested: enabled => Services.ThemeService.syncTelegramWallpaper(enabled)
                        onCopyRequested: Services.System.command(["wl-copy", "--", Services.ThemeService.telegramThemePath])
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: page.tab === 2
                    spacing: 8
                    Section { text: qsTr("Transitions") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 5
                        Toggle { title: qsTr("Theme animation"); setting: "animate" }
                        Toggle { title: qsTr("Theme on wallpaper change"); setting: "automatic" }
                    }
                    RowLayout {
                        C.Label { text: qsTr("Transition duration (ms)") }
                        C.Field {
                            Layout.preferredWidth: 75
                            text: String(page.draft.duration)
                            Accessible.name: qsTr("Transition duration (ms)")
                            validator: IntValidator { bottom: 0; top: 1000 }
                            onEditingFinished: if (acceptableInput) page.edit("duration", Number(text))
                        }
                    }
                    Section { text: qsTr("Theme maintenance") }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 4
                        C.Action {
                            text: qsTr("Clear cache")
                            enabled: !Services.ThemeService.busy
                            onClicked: Services.ThemeService.run("clear-cache")
                        }
                        C.Action {
                            text: qsTr("Restore previous theme")
                            enabled: !Services.ThemeService.busy && Services.ThemeService.previous !== null
                            onClicked: {
                                if (Services.ThemeService.run("rollback")) page.applyingAction = "rollback";
                            }
                        }
                        C.Action {
                            text: qsTr("Restore defaults")
                            onClicked: {
                                page.draft = Object.assign({}, Services.ThemeService.defaults, {preset: "field-notes"});
                                page.dirty = true;
                            }
                        }
                    }
                    Section { text: qsTr("Import and export") }
                    ColumnLayout {
                        Layout.fillWidth: true
                        C.Field {
                            id: themeFile
                            Layout.fillWidth: true
                            placeholderText: qsTr("Theme file path")
                        }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 4
                            C.Action {
                                text: qsTr("Import")
                                enabled: !Services.ThemeService.busy && themeFile.text.startsWith("/")
                                onClicked: {
                                    if (Services.ThemeService.run("import", themeFile.text)) page.applyingAction = "import";
                                }
                            }
                            C.Action {
                                text: qsTr("Export")
                                enabled: !Services.ThemeService.busy && Services.ThemeService.active && themeFile.text.startsWith("/")
                                onClicked: Services.ThemeService.run("export", themeFile.text)
                            }
                        }
                    }
                }

            }
        }

        C.Label {
            Layout.fillWidth: true
            visible: !!Services.ThemeService.error
            text: Services.ThemeService.error
            color: Theme.error
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }

        RowLayout {
            C.Label {
                Layout.fillWidth: true
                text: Services.ThemeService.busy ? qsTr("Working…") : Services.ThemeService.name
                elide: Text.ElideRight
            }
            C.Action {
                text: page.dirty ? qsTr("Apply") : qsTr("Regenerate")
                enabled: !Services.ThemeService.busy
                onClicked: {
                    if (Services.ThemeService.apply(page.draft)) page.applyingAction = "apply";
                }
            }
        }
    }
}
