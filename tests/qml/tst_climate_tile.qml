import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted
import "util.js" as Util

Item {
    id: root
    width: 400
    height: 300

    MockHaManager { id: ha }
    Component {
        id: tileComp
        Frosted.ClimateTile { width: 380; haManager: ha; entityId: "climate.alex_bedroom_aircon" }
    }

    TestCase {
        name: "ClimateTile"
        when: windowShown

        function init() {
            ha.reset();
            ha.setEntity("climate.alex_bedroom_aircon", "cool", { friendly_name: "Alex Bedroom Aircon", temperature: 24,
                min_temp: 16, max_temp: 30, target_temp_step: 1, hvac_modes: ["off", "cool", "dry", "fan_only"] });
        }

        function test_one_chip_per_mode_with_current_highlighted() {
            var t = createTemporaryObject(tileComp, root);
            var chips = Util.findAll(t, "modeChip");
            compare(chips.length, 3);
            compare(chips.filter(function (c) { return c.current; }).map(function (c) { return c.modelData; }), ["cool"]);
            compare(findChild(t, "stateLabel").text, "Cool");
            compare(findChild(t, "tempLabel").text, "24\u00b0");
        }

        function test_mode_chip_sets_mode() {
            var t = createTemporaryObject(tileComp, root);
            mouseClick(Util.findAll(t, "modeChip")[1]);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].service, "set_hvac_mode");
            compare(ha.calls[0].data.hvac_mode, "dry");
        }

        function test_drag_sends_once_on_release() {
            var t = createTemporaryObject(tileComp, root);
            var pill = findChild(t, "climatePill");
            // whole pill = 14 degrees (16-30); a third of the width to the left is about -5
            mouseDrag(pill, pill.width / 2, pill.height / 2, -pill.width / 3, 0);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].service, "set_temperature");
            compare(ha.calls[0].data.temperature, 19);
            compare(findChild(t, "tempLabel").text, "19\u00b0");
        }

        function test_wheel_sends_once_after_pause() {
            var t = createTemporaryObject(tileComp, root);
            var pill = findChild(t, "climatePill");
            mouseWheel(pill, 20, 20, 0, 120);
            mouseWheel(pill, 20, 20, 0, 120);
            compare(ha.calls.length, 0);
            compare(findChild(t, "tempLabel").text, "26\u00b0");
            tryVerify(function () { return ha.calls.length === 1; }, 2000);
            compare(ha.calls[0].data.temperature, 26);
        }

        function test_drag_ignored_while_off() {
            ha.setEntity("climate.alex_bedroom_aircon", "off", { hvac_modes: ["off", "cool"], temperature: 24, min_temp: 16, max_temp: 30 });
            var t = createTemporaryObject(tileComp, root);
            var pill = findChild(t, "climatePill");
            mouseWheel(pill, 20, 20, 0, 120);
            wait(800);
            compare(ha.calls.length, 0);
            compare(findChild(t, "tempLabel").text, "Off");
        }

        function test_no_target_starts_mid_range() {
            ha.setEntity("climate.alex_bedroom_aircon", "cool", { hvac_modes: ["off", "cool"], temperature: null,
                min_temp: 16, max_temp: 31, target_temp_step: 0.5 });
            var t = createTemporaryObject(tileComp, root);
            compare(findChild(t, "tempLabel").text, "--");
            mouseWheel(findChild(t, "climatePill"), 20, 20, 0, 120);
            compare(findChild(t, "tempLabel").text, "24.0\u00b0");
        }

        function test_header_turns_off_then_on_in_cool() {
            var t = createTemporaryObject(tileComp, root);
            mouseClick(findChild(t, "climateToggle"));
            compare(ha.calls[0].service, "turn_off");
            ha.setEntity("climate.alex_bedroom_aircon", "off", { hvac_modes: ["off", "cool", "dry", "fan_only"], temperature: 24 });
            mouseClick(findChild(t, "climateToggle"));
            compare(ha.calls[1].service, "set_hvac_mode");
            compare(ha.calls[1].data.hvac_mode, "cool");
        }
    }
}
