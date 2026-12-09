import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt.labs.folderlistmodel
import Quickshell
import "../../components" as C
import "../../services" as Services
import "../../themes"

C.ManagedPopup {
    id: picker
    anchors.top: false
    margins.top: 0
    timed: false
    implicitWidth: Math.min(872, (screen?.width ?? 896) - 24)
    implicitHeight: body.implicitHeight + 24
    readonly property int columns: 4
    property int applyRequest: -1
    property bool appliedSelection: false
    property var previewPalette: null
    function previewCurrent() {
        if (thumbnails.currentIndex < 0 || !images.count) return;
        const path = images.get(thumbnails.currentIndex, "filePath");
        Services.ThemeService.previewWallpaper(path, palette => {
            if (thumbnails.currentIndex >= 0
                    && images.get(thumbnails.currentIndex, "filePath") === path)
                previewPalette = palette;
        });
    }
    closeDuration: appliedSelection && !Theme.reducedMotion ? 180 : Theme.exitDuration
    readonly property string directory: {
        const path = Services.State.wallpaperDirectory;
        if (path.startsWith("/")) return path;
        return Quickshell.env("HOME") + "/" + path.replace(/^~\//, "");
    }

    function apply(path) {
        if (path && !closing) applyRequest = WallpaperTransition.request(path);
    }

    Connections {
        target: WallpaperTransition
        function onApplied(requestId) {
            if (requestId !== picker.applyRequest) return;
            picker.appliedSelection = true;
            picker.closePopup();
        }
    }
    Binding {
        target: body.parent
        property: "scale"
        value: closeScale.value
    }
    NumberAnimation {
        id: shrink
        target: closeScale
        property: "value"
        to: 0.97
        duration: picker.closeDuration
        easing.type: Easing.OutCubic
    }
    QtObject { id: closeScale; property real value: 1 }
    onClosingChanged: if (closing && appliedSelection) shrink.start()

    FolderListModel {
        id: images
        folder: "file://" + picker.directory.split("/").map(encodeURIComponent).join("/")
        showDirs: false
        sortField: FolderListModel.Name
        nameFilters: {
            const query = filter.text.trim().replace(/[\[\]?*]/g, character => "[" + character + "]");
            return ["png", "jpg", "jpeg", "webp"].map(extension => "*" + query + "*." + extension);
        }
    }

    ColumnLayout {
        id: body
        anchors { fill: parent; margins: 12 }
        spacing: 9

        C.Field {
            id: filter
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            placeholderText: qsTr("Search wallpapers")
            Accessible.name: placeholderText
            leftPadding: 32
            Component.onCompleted: forceActiveFocus()
            onTextChanged: {
                thumbnails.currentIndex = 0;
                thumbnails.positionViewAtBeginning();
            }
            onAccepted: if (images.count) picker.apply(images.get(Math.max(0, thumbnails.currentIndex), "filePath"))
            Keys.onEscapePressed: picker.closePopup()
            Keys.onUpPressed: thumbnails.moveCurrentIndexUp()
            Keys.onDownPressed: thumbnails.moveCurrentIndexDown()
            Keys.onLeftPressed: event => {
                event.accepted = event.modifiers === Qt.NoModifier;
                if (event.accepted) thumbnails.moveCurrentIndexLeft();
            }
            Keys.onRightPressed: event => {
                event.accepted = event.modifiers === Qt.NoModifier;
                if (event.accepted) thumbnails.moveCurrentIndexRight();
            }
            C.Symbol {
                name: "system-search-symbolic"
                tint: Theme.secondary
                anchors { left: parent.left; leftMargin: 9; verticalCenter: parent.verticalCenter }
            }
        }

        RowLayout {
            C.Action {
                text: qsTr("Preview colors")
                enabled: images.count > 0 && !Services.ThemeService.busy
                onClicked: picker.previewCurrent()
            }
            C.Action {
                text: qsTr("Appearance")
                onClicked: Services.State.toggle("appearance", picker.screen)
            }
            Repeater {
                model: picker.previewPalette ? ["background", "surface", "foreground", "foregroundSecondary",
                    "accent", "accentSecondary", "success", "warning"] : []
                Rectangle {
                    required property string modelData
                    implicitWidth: 18
                    implicitHeight: 18
                    radius: 3
                    border.color: Theme.panelBorder
                    color: picker.previewPalette.colors[modelData]
                }
            }
        }

        GridView {
            id: thumbnails
            Layout.fillWidth: true
            onCurrentIndexChanged: picker.previewPalette = null
            readonly property int rows: Math.max(1, Math.min(Math.ceil(count / picker.columns),
                Math.floor(((picker.screen?.height ?? 768) - 167) / cellHeight), 4))
            Layout.preferredHeight: rows * cellHeight
            visible: count > 0
            clip: true
            cacheBuffer: cellHeight
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            cellWidth: Math.floor((picker.implicitWidth - 24) / picker.columns)
            cellHeight: Math.floor((cellWidth - 16) * 9 / 16) + 35
            model: images
            currentIndex: 0

            ScrollBar.vertical: ScrollBar {
                id: scrollBar
                policy: ScrollBar.AsNeeded
                visible: size < 1
                width: 5
                z: 2
                padding: 0
                contentItem: Rectangle {
                    radius: width / 2
                    color: scrollBar.pressed ? Theme.moss : Theme.secondary
                }
            }

            delegate: Item {
                id: cell
                required property int index
                required property string fileName
                required property string filePath
                required property url fileUrl
                width: thumbnails.cellWidth
                height: thumbnails.cellHeight
                readonly property bool applied: Services.State.wallpaperFor(picker.screen?.name ?? "") === filePath
                Accessible.name: fileName
                Accessible.selected: GridView.isCurrentItem
                Accessible.role: Accessible.ListItem
                Accessible.onPressAction: picker.apply(filePath)

                Rectangle {
                    anchors { fill: parent; rightMargin: 6; bottomMargin: 6 }
                    color: cell.GridView.isCurrentItem || hover.hovered ? Theme.activeSurface : "transparent"
                    border.color: cell.GridView.isCurrentItem || cell.applied ? Theme.moss : "transparent"
                    Behavior on border.color { ColorAnimation { duration: Theme.duration } }
                    radius: Theme.radius
                    Behavior on color { enabled: !Theme.transitioning; ColorAnimation { duration: Theme.duration } }

                    ColumnLayout {
                        anchors { fill: parent; margins: 5 }
                        spacing: 4
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.floor((thumbnails.cellWidth - 16) * 9 / 16)
                            clip: true
                            C.Symbol {
                                anchors.centerIn: parent
                                visible: thumbnail.status !== Image.Ready
                                name: thumbnail.status === Image.Error ? "image-missing-symbolic" : "image-x-generic-symbolic"
                                tint: Theme.secondary
                            }
                            Image {
                                id: thumbnail
                                anchors.fill: parent
                                source: cell.fileUrl
                                autoTransform: true
                                sourceSize: Qt.size(320, 240)
                                asynchronous: true
                                cache: true
                                opacity: status === Image.Ready ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Theme.duration } }
                                fillMode: Image.PreserveAspectCrop
                            }
                            Rectangle {
                                visible: cell.applied
                                anchors { top: parent.top; right: parent.right; margins: 5 }
                                width: 24
                                height: 24
                                radius: Theme.radius
                                color: Theme.ground
                                C.Symbol { anchors.centerIn: parent; name: "object-select-symbolic"; tint: Theme.moss }
                            }
                        }
                        C.Label { Layout.fillWidth: true; text: cell.fileName; color: Theme.secondary; font.pixelSize: Theme.captionSize }
                    }
                    HoverHandler { id: hover }
                    TapHandler {
                        onTapped: {
                            thumbnails.currentIndex = cell.index;
                            picker.apply(cell.filePath);
                            filter.forceActiveFocus();
                        }
                    }
                }
            }
        }

        C.Label {
            Layout.fillWidth: true
            Layout.preferredHeight: 70
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            visible: !images.count
            text: filter.text ? qsTr("No matching images") : qsTr("No images in %1").arg(picker.directory)
            color: Theme.secondary
        }
        C.Label {
            Layout.fillWidth: true
            text: qsTr("Enter Apply   ·   Esc Close")
            color: Theme.secondary
            font.pixelSize: Theme.captionSize
        }
    }
}
