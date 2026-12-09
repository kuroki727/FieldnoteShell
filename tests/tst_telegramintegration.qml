import QtQuick
import QtQuick.Layouts
import QtTest
import "../modules/settings"
import "../themes"

TestCase {
    id: test
    name: "TelegramIntegration"
    when: windowShown

    Component {
        id: fixture
        ColumnLayout {
            property alias integration: integration
            property alias neighbor: neighbor
            width: 420
            TelegramIntegration {
                id: integration
                Layout.fillWidth: true
                available: true
                busy: false
                selected: false
                wallpaperSelected: true
            }
            Item { id: neighbor; implicitHeight: 24 }
        }
    }

    function cleanup() {
        Theme.index = 0;
        Theme.reducedMotion = false;
    }

    function test_toggle_availability() {
        const layout = createTemporaryObject(fixture, test.parent);
        verify(layout);
        const integration = layout.integration;
        const toggle = findChild(integration, "telegramToggle");
        compare(toggle.stateLabel, "Off");
        integration.selected = true;
        compare(toggle.stateLabel, "On");
        integration.busy = true;
        verify(!toggle.enabled);
        integration.busy = false;
        integration.available = false;
        compare(toggle.stateLabel, "Unavailable");
        verify(!toggle.enabled);
    }

    function test_details_data() {
        return [
            {tag: "dark", palette: 0},
            {tag: "light", palette: 4},
        ];
    }

    function test_details(row) {
        Theme.index = row.palette;
        const layout = createTemporaryObject(fixture, test.parent);
        verify(layout);
        const integration = layout.integration;
        const details = findChild(integration, "telegramDetails");
        const wallpaper = findChild(integration, "telegramWallpaperToggle");
        const copyPath = findChild(integration, "telegramCopyPath");
        const toggle = findChild(integration, "telegramToggle");
        verify(!wallpaper.visible && !copyPath.visible);
        compare(details.height, 0);
        const originalY = layout.neighbor.y;

        integration.selected = true;
        tryVerify(() => details.progress > 0 && details.progress < 1);
        tryVerify(() => layout.neighbor.y > originalY && details.progress < 1);
        tryCompare(details, "progress", 1);
        verify(wallpaper.visible && copyPath.visible);
        verify(wallpaper.x + wallpaper.parent.x > toggle.x);
        compare(wallpaper.contentItem.color, Theme.moss);
        compare(copyPath.contentItem.color, Theme.ink);
        const expandedY = layout.neighbor.y;
        integration.wallpaperSelected = false;
        compare(wallpaper.contentItem.color, Theme.ink);

        integration.selected = false;
        verify(!wallpaper.enabled && !copyPath.enabled);
        tryVerify(() => details.progress < 1 && details.progress > 0);
        tryVerify(() => layout.neighbor.y < expandedY && details.progress > 0);
        tryCompare(details, "progress", 0);
        tryCompare(layout.neighbor, "y", originalY);
        verify(!wallpaper.visible && !copyPath.visible);

        Theme.reducedMotion = true;
        integration.selected = true;
        compare(details.progress, 1);
        verify(!wallpaper.selected);
        integration.available = false;
        compare(details.progress, 0);
        verify(!toggle.enabled && !wallpaper.visible && !copyPath.visible);
    }
}
