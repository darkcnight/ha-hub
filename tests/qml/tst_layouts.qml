import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted
import "../../contents/ui/frosted/brightness.js" as Bright
import "fixtures.js" as Fixtures
import "util.js" as Util

Item {
    id: root
    width: 400
    height: 800

    MockHaManager { id: ha }
    Component { id: tilesComp; Frosted.TilesLayout { width: 380 } }
    Component { id: ccComp; Frosted.ControlCentreLayout { width: 380 } }

    TestCase {
        name: "Layouts"
        when: windowShown

        property var groups
        property var labels

        function init() {
            Fixtures.bedroom(ha);
            groups = Bright.groupFavourites(Bright.parseFavourites(Fixtures.BEDROOM_FAVOURITES));
            labels = Bright.labelsByGroup(groups, function (id) { return ha.getEntity(id).attributes.friendly_name; }).labels;
        }

        function test_tiles_lights_three_across_then_round_buttons() {
            var t = createTemporaryObject(tilesComp, root, { haManager: ha, groups: groups, labels: labels });
            var tiles = Util.findAll(t, "glassTile");
            compare(tiles.length, 3);
            compare(tiles[0].width, tiles[2].width);
            verify(tiles[0].width * 3 <= t.width);
            compare(tiles[2].mapToItem(t, 0, 0).y, tiles[0].mapToItem(t, 0, 0).y);
            compare(findChild(tiles[1], "nameLabel").text, "Downlights");
            var buttons = Util.findAll(t, "roundButton");
            compare(buttons.length, 4);
            compare(buttons[0].entityId, "script.alex_bedroom_reset_default");
            verify(buttons[0].width * 4 <= t.width);
            compare(buttons[3].mapToItem(t, 0, 0).y, buttons[0].mapToItem(t, 0, 0).y);
            verify(!findChild(buttons[1], "nameLabel").visible);
        }

        function test_tiles_fan_gets_a_full_row_with_its_light() {
            Fixtures.studyFan(ha);
            var ids = Bright.parseFavourites(Fixtures.BEDROOM_FAVOURITES).concat(["fan.study_fan", "button.study_fan_light"]);
            var g = Bright.groupFavourites(ids);
            var t = createTemporaryObject(tilesComp, root, { haManager: ha, groups: g, labels: labels });
            compare(Util.findAll(t, "glassTile").length, 3);
            compare(Util.findAll(t, "roundButton").length, 4);
            var fans = Util.findAll(t, "fanTile");
            compare(fans.length, 1);
            compare(fans[0].width, t.width);
            compare(fans[0].lightId, "button.study_fan_light");
        }

        function test_tiles_custom_order() {
            var t = createTemporaryObject(tilesComp, root, { haManager: ha, groups: ({ other: ["script.alex_bedroom_sunrise"] }), order: ["other"] });
            compare(Util.findAll(t, "glassTile").length, 1);
        }

        function test_control_centre_has_pills_and_buttons() {
            var cc = createTemporaryObject(ccComp, root, { haManager: ha, groups: groups, labels: labels });
            var pills = Util.findAll(cc, "lightPill");
            compare(pills.length, 3);
            compare(pills.map(function (p) { return p.label; }), ["Lights", "Downlights", "LED Strip 01"]);
            var buttons = Util.findAll(cc, "roundButton");
            compare(buttons.length, 4);
            compare(buttons.map(function (b) { return b.label; }), ["Reset to Default", "Doorbell Notify", "Privacy", "Sunrise"]);
            compare(Util.findAll(cc, "glassTile").length, 0);
        }

        function test_control_centre_button_captions_wrap_not_truncate() {
            var cc = createTemporaryObject(ccComp, root, { haManager: ha, groups: groups, labels: labels });
            var buttons = Util.findAll(cc, "roundButton");
            var captions = buttons.map(function (b) { return findChild(b, "nameLabel"); });
            captions.forEach(function (c) {
                compare(c.truncated, false, c.text);
                verify(c.lineCount <= 2);
            });
            compare(captions[0].text, "Reset to Default");
            compare(buttons[0].height, buttons[2].height);
        }

        function test_control_centre_pill_scroll_reaches_ha() {
            var cc = createTemporaryObject(ccComp, root, { haManager: ha, groups: groups, labels: labels });
            var pill = Util.findAll(cc, "lightPill")[1];
            var body = findChild(pill, "body");
            mouseWheel(body, body.width / 2, body.height / 2, 0, 120);
            tryVerify(function () { return ha.calls.length === 1; }, 2000);
            compare(ha.calls[0].entityId, "light.alex_bedroom_downlights");
            compare(ha.calls[0].data.brightness_pct, 30);
        }

        function test_control_centre_shows_fan_tile() {
            Fixtures.studyFan(ha);
            var g = Bright.groupFavourites(["fan.study_fan", "button.study_fan_light", "input_boolean.privacy_alex"]);
            var cc = createTemporaryObject(ccComp, root, { haManager: ha, groups: g });
            compare(Util.findAll(cc, "fanTile").length, 1);
            compare(Util.findAll(cc, "roundButton").length, 1);
        }

        function test_control_centre_wraps_pills_after_four() {
            var g = Bright.groupFavourites(["light.1", "light.2", "light.3", "light.4", "light.5"]);
            var cc = createTemporaryObject(ccComp, root, { haManager: ha, groups: g });
            var pills = Util.findAll(cc, "lightPill");
            compare(pills.length, 5);
            verify(pills[4].mapToItem(cc, 0, 0).y > pills[0].mapToItem(cc, 0, 0).y);
        }
    }
}
