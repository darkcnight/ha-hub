import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted
import "fixtures.js" as Fixtures
import "util.js" as Util

Item {
    id: root
    width: 400
    height: 300

    MockHaManager { id: ha }
    Component {
        id: fanComp
        Frosted.FanTile { width: 380; haManager: ha; entityId: "fan.study_fan"; lightId: "button.study_fan_light" }
    }

    TestCase {
        name: "FanTile"
        when: windowShown

        function init() {
            ha.reset();
            Fixtures.studyFan(ha);
        }

        function test_one_chip_per_speed_with_current_highlighted() {
            var f = createTemporaryObject(fanComp, root);
            var chips = Util.findAll(f, "speedChip");
            compare(chips.length, 6);
            compare(chips.filter(function (c) { return c.current; }).map(function (c) { return c.speed; }), [3]);
            compare(findChild(f, "stateLabel").text, "Speed 3");
        }

        function test_tapping_a_chip_sets_that_speed_at_once() {
            var f = createTemporaryObject(fanComp, root);
            var chip = Util.findAll(f, "speedChip")[4];
            mouseClick(chip);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].domain, "fan");
            compare(ha.calls[0].service, "set_percentage");
            compare(ha.calls[0].data.percentage, 83);
            verify(chip.current);
        }

        function test_unconfirmed_speed_falls_back_after_timeout() {
            var f = createTemporaryObject(fanComp, root);
            var chips = Util.findAll(f, "speedChip");
            mouseClick(chips[0]);
            verify(chips[0].current);
            tryVerify(function () { return chips[2].current && !chips[0].current; }, 4000);
        }

        function test_fan_off_highlights_nothing() {
            ha.setEntity("fan.study_fan", "off", { friendly_name: "Study Fan", percentage: 0, percentage_step: 16.666666666666668 });
            var f = createTemporaryObject(fanComp, root);
            compare(Util.findAll(f, "speedChip").filter(function (c) { return c.current; }).length, 0);
            compare(findChild(f, "stateLabel").text, "Off");
        }

        function test_header_toggles_fan_and_bulb_presses_light() {
            var f = createTemporaryObject(fanComp, root);
            mouseClick(findChild(f, "fanToggle"));
            compare(ha.calls[0].domain, "homeassistant");
            compare(ha.calls[0].service, "toggle");
            compare(ha.calls[0].entityId, "fan.study_fan");
            mouseClick(findChild(f, "fanLightButton"));
            compare(ha.calls[1].domain, "button");
            compare(ha.calls[1].service, "press");
            compare(ha.calls[1].entityId, "button.study_fan_light");
        }

        function test_no_light_hides_bulb() {
            var f = createTemporaryObject(fanComp, root, { lightId: "" });
            verify(!findChild(f, "fanLightButton").visible);
        }
    }
}
