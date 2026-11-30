import QtQuick
import QtTest
import "../modules/launcher/Search.js" as Search
import "../themes"
import "../modules/dashboard" as Dashboard

TestCase {
    name: "Fieldnote"
    function test_calculation() {
        compare(Search.calculate("2 * (3 + 4) - -0.5"), 14.5);
        compare(Search.calculate("3%2"), 1);
        compare(Search.calculate("1 / 0"), null);
        compare(Search.calculate("1;Qt.quit()"), null);
        compare(Search.calculate("2 3"), null);
        compare(Search.calculate("(2 + 1"), null);
    }
    function test_search() {
        verify(Search.score("Kitty Terminal", "kit") > Search.score("Toolkit", "kit"));
        verify(isFinite(Search.score("Fieldnote", "fnt")));
        compare(Search.score("Kitty", "xyz"), -Infinity);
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
