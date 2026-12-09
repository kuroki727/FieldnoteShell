pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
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

    function edit(key, value) {
        draft = Object.assign({}, draft, {[key]: value});
        dirty = true;
    }

    function refresh(ok) {
        if (ok) {
            draft = Object.assign({}, Services.ThemeService.settings);
            dirty = false;
        }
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
    }

    component Section: C.Label {
        font.pixelSize: Theme.menuHeadingSize
        font.weight: Theme.headingWeight
        Layout.topMargin: 8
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
            C.Action {
                text: qsTr("Integrations")
                Accessible.description: qsTr("Jump to application integrations")
                onClicked: {
                    appearanceScroll.cancelFlick();
                    const sectionY = integrationsHeading.mapToItem(form, 0, 0).y;
                    appearanceScroll.contentY = Math.min(sectionY,
                        Math.max(0, appearanceScroll.contentHeight - appearanceScroll.height));
                }
            }
            C.Action { text: qsTr("Close"); onClicked: page.closePopup() }
        }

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
                width: parent.width - 14
                spacing: 7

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
                    Layout.fillWidth: true
                    spacing: 5
                    Repeater {
                        model: Object.keys(Services.ThemeService.catalog).map(key => [key, Services.ThemeService.catalog[key]])
                        Rectangle {
                            id: card
                            required property var modelData
                            width: 166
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
                        C.Label { text: sliderRow.modelData[1]; Layout.preferredWidth: 160 }
                        Slider {
                            id: slider
                            Layout.fillWidth: true
                            Accessible.name: sliderRow.modelData[1]
                            from: 0; to: 100; stepSize: 1
                            value: page.draft[sliderRow.modelData[0]]
                            onMoved: page.edit(sliderRow.modelData[0], Math.round(value))
                            background: Rectangle {
                                x: slider.leftPadding
                                y: slider.topPadding + (slider.availableHeight - height) / 2
                                width: slider.availableWidth; height: 4; radius: 2
                                color: Theme.border
                                Rectangle { width: slider.visualPosition * parent.width; height: parent.height; radius: 2; color: Theme.slider }
                            }
                            handle: Rectangle {
                                x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                                y: slider.topPadding + (slider.availableHeight - height) / 2
                                implicitWidth: 14; implicitHeight: 14; radius: 7
                                color: Theme.slider
                                border.color: slider.activeFocus ? Theme.ink : Theme.ground
                            }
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

                Section {
                    id: integrationsHeading
                    text: qsTr("Integrations")
                }
                C.Label { text: qsTr("Fieldnote Shell · Always on") }
                Flow {
                    Layout.fillWidth: true
                    spacing: 5
                    Toggle { title: "Hyprland"; setting: "hyprland" }
                    Toggle { title: "Hyprlock"; setting: "lock" }
                    Toggle { title: "Kitty"; setting: "terminal" }
                    Toggle { title: "GTK"; setting: "gtk" }
                    Toggle { title: "Fuzzel"; setting: "fuzzel" }
                    Toggle {
                        title: "btop"
                        setting: "btop"
                        selected: Services.ThemeService.settings.btop
                        enabled: Services.ThemeService.btopAvailable && !Services.ThemeService.busy
                        text: Services.ThemeService.btopAvailable
                            ? title + (selected ? qsTr(" · On") : qsTr(" · Off"))
                            : qsTr("btop · Unavailable")
                        Accessible.name: qsTr("Sync btop theme")
                        Accessible.description: qsTr("Automatically synchronize btop colors with the current Chroma palette.")
                        ToolTip.text: Services.ThemeService.btopAvailable
                            ? Accessible.description : qsTr("btop is not installed")
                        ToolTip.visible: hovered
                        activate: () => Services.ThemeService.syncBtop(!selected)
                    }
                    Toggle {
                        title: "Neovim"
                        setting: "neovim"
                        selected: Services.ThemeService.settings.neovim
                        enabled: (Services.ThemeService.neovimAvailable || selected) && !Services.ThemeService.busy
                        text: Services.ThemeService.neovimAvailable || selected
                            ? title + (selected ? qsTr(" · On") : qsTr(" · Off"))
                            : qsTr("Neovim · Unavailable")
                        Accessible.name: qsTr("Sync Neovim theme")
                        Accessible.description: qsTr("Synchronize the Chroma colorscheme in running Neovim instances.")
                        ToolTip.text: Services.ThemeService.neovimAvailable
                            ? Accessible.description
                            : (Services.ThemeService.neovimUnavailableReason || qsTr("Neovim is unavailable"))
                        ToolTip.visible: hovered
                        activate: () => Services.ThemeService.syncNeovim(!selected)
                    }
                    Toggle {
                        title: "Obsidian"
                        setting: "obsidian"
                        selected: Services.ThemeService.settings.obsidian
                        enabled: Services.ThemeService.obsidianAvailable && !Services.ThemeService.busy
                        text: Services.ThemeService.obsidianAvailable
                            ? title + (selected ? qsTr(" · On") : qsTr(" · Off"))
                            : qsTr("Obsidian · Unavailable")
                        Accessible.name: qsTr("Sync Obsidian theme")
                        Accessible.description: qsTr("Synchronize the Chroma CSS snippet in the configured Obsidian vault.")
                        ToolTip.text: Services.ThemeService.obsidianAvailable
                            ? Accessible.description
                            : (Services.ThemeService.obsidianUnavailableReason || qsTr("Obsidian or its vault is unavailable"))
                        ToolTip.visible: hovered
                        activate: () => Services.ThemeService.syncObsidian(!selected)
                    }
                }

                TelegramIntegration {
                    Layout.fillWidth: true
                    available: Services.ThemeService.telegramAvailable
                    busy: Services.ThemeService.busy
                    selected: Services.ThemeService.settings.telegram
                    wallpaperSelected: Services.ThemeService.settings.telegramWallpaper
                    unavailableReason: Services.ThemeService.telegramUnavailableReason
                    onToggleRequested: enabled => Services.ThemeService.syncTelegram(enabled)
                    onWallpaperToggleRequested: enabled => Services.ThemeService.syncTelegramWallpaper(enabled)
                    onCopyRequested: Services.System.command(["wl-copy", "--", Services.ThemeService.telegramThemePath])
                }

                Section { text: qsTr("Advanced") }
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
                Flow {
                    Layout.fillWidth: true
                    spacing: 5
                    C.Action {
                        text: qsTr("Clear cache")
                        enabled: !Services.ThemeService.busy
                        onClicked: Services.ThemeService.run("clear-cache")
                    }
                    C.Action {
                        text: qsTr("Restore previous theme")
                        enabled: !Services.ThemeService.busy && Services.ThemeService.previous !== null
                        onClicked: Services.ThemeService.run("rollback", undefined, page.refresh)
                    }
                    C.Action {
                        text: qsTr("Restore defaults")
                        onClicked: {
                            page.draft = Object.assign({}, Services.ThemeService.defaults, {preset: "field-notes"});
                            page.dirty = true;
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    C.Field {
                        id: themeFile
                        Layout.fillWidth: true
                        placeholderText: qsTr("Theme file path")
                    }
                    C.Action {
                        text: qsTr("Import")
                        enabled: !Services.ThemeService.busy && themeFile.text.startsWith("/")
                        onClicked: Services.ThemeService.run("import", themeFile.text, page.refresh)
                    }
                    C.Action {
                        text: qsTr("Export")
                        enabled: !Services.ThemeService.busy && Services.ThemeService.active && themeFile.text.startsWith("/")
                        onClicked: Services.ThemeService.run("export", themeFile.text)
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
                    themeFile.forceActiveFocus();
                    Services.ThemeService.apply(page.draft, page.refresh);
                }
            }
        }
    }
}
