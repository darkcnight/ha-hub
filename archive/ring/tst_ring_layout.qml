import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted
import "../../contents/ui/frosted/brightness.js" as Bright
import "fixtures.js" as Fixtures
import "util.js" as Util

Item {
    id: root
    width: 400
    height: 900

    MockHaManager { id: ha }
    Component { id: ringComp; Frosted.RingLayout { width: 380 } }

    TestCase {
        name: "RingLayout"
        when: windowShown

        property var groups
        property var naming

        function init() {
            Fixtures.bedroom(ha);
            groups = Bright.groupFavourites(Bright.parseFavourites(Fixtures.BEDROOM_FAVOURITES));
            naming = Bright.labelsByGroup(groups, function (id) { return ha.getEntity(id).attributes.friendly_name; });
        }

        function make(g) {
            return createTemporaryObject(ringComp, root, { haManager: ha, groups: g || groups, labels: naming.labels, title: naming.title });
        }

        function test_title_dial_and_chips() {
            var r = make();
            compare(findChild(r, "ringTitle").text, "Alex Bedroom");
            compare(r.dial.lightIds.length, 3);
            var chips = Util.findAll(r, "glassChip");
            compare(chips.length, 4);
            compare(chips.map(function (c) { return c.label; }), ["Doorbell Notify", "Privacy", "Reset to Default", "Sunrise"]);
            compare(Util.findAll(r, "glassTile").length, 0);
        }

        function test_more_than_four_lights_overflow_to_tiles() {
            var g = { lights: ["light.1", "light.2", "light.3", "light.4", "light.5", "light.6"], toggles: [], actions: [], other: [] };
            var r = make(g);
            compare(r.dial.lightIds.length, 4);
            var tiles = Util.findAll(r, "glassTile");
            compare(tiles.map(function (t) { return t.entityId; }), ["light.5", "light.6"]);
        }

        function test_glass_warms_with_brightness() {
            var r = make();
            var panel = findChild(r, "dialPanel");
            var before = panel.warmth;
            ha.setEntity("light.alex_bedroom_led_strip_01", "on", { brightness: 255, supported_color_modes: ["color_temp"] });
            verify(panel.warmth > before);
            compare(panel.warmth, Bright.ringTint(r.dial.averagePct));
        }
    }
}
