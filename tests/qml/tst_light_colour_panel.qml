import QtQuick
import QtQuick.Layouts
import QtTest
import org.kde.kirigami as Kirigami
import "../../contents/ui/frosted" as Frosted
import "../../contents/ui/frosted/brightness.js" as Bright
import "util.js" as Util

Rectangle {
    id: root
    width: Kirigami.Units.gridUnit * 21
    height: Kirigami.Units.gridUnit * 12
    color: "#23262d"

    MockHaManager { id: ha }
    readonly property string lid: "light.alex_bedroom_downlights"

    Component {
        id: pageComp
        Frosted.GlassPanel {
            x: 8; y: 8
            width: root.width - 16
            height: row.implicitHeight + Kirigami.Units.gridUnit * 1.5
            property alias panel: p
        RowLayout {
            id: row
            anchors.fill: parent
            anchors.margins: Kirigami.Units.gridUnit * 0.75
            spacing: Kirigami.Units.largeSpacing
            Frosted.LightPill {
                Layout.preferredWidth: Kirigami.Units.gridUnit * 5
                Layout.preferredHeight: Kirigami.Units.gridUnit * 10
                haManager: ha; entityId: root.lid; showLabel: false
                fillColor: Bright.lightColour(ha.getEntity(root.lid).attributes, true) || Bright.AMBER
            }
            Frosted.LightColourPanel { id: p; Layout.fillWidth: true; Layout.alignment: Qt.AlignTop; haManager: ha; entityId: root.lid }
        }
        }
    }

    function setLight(attrs) {
        ha.reset();
        ha.setEntity(lid, "on", Object.assign({ friendly_name: "Alex Bedroom Downlights", brightness: 158,
            supported_color_modes: ["color_temp", "xy"], min_color_temp_kelvin: 2020, max_color_temp_kelvin: 6329 }, attrs));
    }

    TestCase {
        name: "LightColourPanel"
        when: windowShown

        function test_opens_on_white_tab_in_colour_temp_mode_with_nearest_step_ringed() {
            setLight({ color_mode: "color_temp", color_temp_kelvin: 2900 });
            var page = createTemporaryObject(pageComp, root);
            var p = page.panel;
            compare(p.shownTab, 1);
            verify(findChild(p, "whiteSwatches").visible);
            verify(!findChild(p, "colourSwatches").visible);
            compare(p.selectedWhite, 1);
            compare(findChild(p, "kelvinLabel").text, "2900 K");
            waitForRendering(root);
            var done = false;
            root.grabToImage(function (r) { r.saveToFile("build/snapshots/light-white.png"); done = true; });
            tryVerify(function () { return done; }, 3000);
        }

        function test_colour_tab_and_swatch_sends_hs_colour() {
            setLight({ color_mode: "xy", hs_color: [28, 96] });
            var page = createTemporaryObject(pageComp, root);
            var p = page.panel;
            compare(p.shownTab, 0);
            compare(p.selectedColour, 1);
            var sw = Util.findAll(p, "colourSwatch");
            compare(sw.length, 7);
            mouseClick(sw[5]);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].service, "turn_on");
            compare(ha.calls[0].data.hs_color, [215, 100]);
            compare(p.selectedColour, 5);
            waitForRendering(root);
            var done = false;
            root.grabToImage(function (r) { r.saveToFile("build/snapshots/light-colour.png"); done = true; });
            tryVerify(function () { return done; }, 3000);
        }

        function test_tabs_switch_and_white_swatch_sends_kelvin() {
            setLight({ color_mode: "xy", hs_color: [28, 96] });
            var p = createTemporaryObject(pageComp, root).panel;
            mouseClick(Util.findAll(p, "modeTab")[1]);
            compare(p.shownTab, 1);
            waitForRendering(root);
            mouseClick(Util.findAll(p, "whiteSwatch")[0]);
            compare(ha.calls[0].data.color_temp_kelvin, 2020);
        }

        function test_plus_opens_wheel_and_done_closes() {
            setLight({ color_mode: "xy", hs_color: [28, 96] });
            var p = createTemporaryObject(pageComp, root).panel;
            mouseClick(findChild(p, "wheelButton"));
            verify(p.wheelOpen);
            verify(findChild(p, "colourWheel").visible);
            verify(!findChild(p, "colourSwatches").visible);
        }

        function test_kelvin_bar_tap_sets_temperature() {
            setLight({ color_mode: "color_temp", color_temp_kelvin: 2900 });
            var p = createTemporaryObject(pageComp, root).panel;
            waitForRendering(root);
            var bar = findChild(p, "kelvinBar");
            mouseClick(bar, bar.width - 1, bar.height / 2);
            compare(ha.calls.length, 1);
            verify(ha.calls[0].data.color_temp_kelvin > 6300);
        }

        function test_white_only_light_hides_tabs() {
            ha.reset();
            ha.setEntity(root.lid, "on", { supported_color_modes: ["color_temp"], color_mode: "color_temp", color_temp_kelvin: 3000 });
            var p = createTemporaryObject(pageComp, root).panel;
            verify(!findChild(p, "modeTabs").visible);
            compare(p.shownTab, 1);
        }

        function test_brightness_only_light_hides_panel() {
            ha.reset();
            ha.setEntity(root.lid, "on", { supported_color_modes: ["brightness"] });
            var p = createTemporaryObject(pageComp, root).panel;
            verify(!p.visible);
        }
    }
}
