import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted

Item {
    id: root
    width: 400
    height: 400

    MockHaManager { id: ha }
    Component { id: tileComp; Frosted.GlassTile { width: 180; height: 64 } }
    Component { id: buttonComp; Frosted.RoundButton {} }
    Component { id: chipComp; Frosted.GlassChip {} }
    Component { id: spyComp; SignalSpy { signalName: "detailsRequested" } }

    TestCase {
        name: "Controls"
        when: windowShown

        function init() {
            ha.reset();
            ha.setEntity("light.desk", "on", { friendly_name: "Desk", brightness: 128, supported_color_modes: ["color_temp"] });
            ha.setEntity("input_boolean.privacy_alex", "off", { friendly_name: "Privacy Alex" });
            ha.setEntity("sensor.temp", "21.5", { friendly_name: "Temperature", unit_of_measurement: "°C" });
            ha.setEntity("script.alex_bedroom_sunrise", "off", { friendly_name: "Sunrise" });
        }

        function make(comp, id, label) {
            return createTemporaryObject(comp, root, { haManager: ha, entityId: id, label: label || "" });
        }

        function test_tile_tap_toggles_a_switch_and_shows_labels() {
            var t = make(tileComp, "input_boolean.privacy_alex", "Privacy");
            compare(findChild(t, "nameLabel").text, "Privacy");
            compare(findChild(t, "stateLabel").text, "Off");
            mouseClick(t, 20, 20);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].domain, "homeassistant");
            compare(ha.calls[0].service, "toggle");
        }

        function test_tile_label_falls_back_to_friendly_name() {
            var t = make(tileComp, "sensor.temp");
            compare(findChild(t, "nameLabel").text, "Temperature");
            compare(findChild(t, "stateLabel").text, "21.5 °C");
        }

        function test_sensor_tile_tap_opens_details() {
            var t = make(tileComp, "sensor.temp");
            var spy = createTemporaryObject(spyComp, root, { target: t });
            mouseClick(t, 20, 20);
            compare(spy.count, 1);
            compare(spy.signalArguments[0][0], "sensor.temp");
            compare(ha.calls.length, 0);
        }

        function test_right_click_opens_details() {
            var t = make(tileComp, "input_boolean.privacy_alex");
            var spy = createTemporaryObject(spyComp, root, { target: t });
            mouseClick(t, 20, 20, Qt.RightButton);
            compare(spy.count, 1);
        }

        function test_light_tile_scroll_changes_brightness() {
            var t = make(tileComp, "light.desk", "Desk");
            compare(findChild(t, "stateLabel").text, "50%");
            mouseWheel(t, 20, 20, 0, 120);
            compare(findChild(t, "stateLabel").text, "55%");
            tryVerify(function () { return ha.calls.length === 1; }, 2000);
            compare(ha.calls[0].service, "turn_on");
            compare(ha.calls[0].data.brightness_pct, 55);
        }

        function test_unavailable_tile_ignores_input() {
            ha.setEntity("light.desk", "unavailable", {});
            var t = make(tileComp, "light.desk");
            mouseClick(t, 20, 20);
            mouseWheel(t, 20, 20, 0, 120);
            wait(400);
            compare(ha.calls.length, 0);
            verify(t.opacity < 1);
        }

        function test_round_button_runs_a_script() {
            var b = make(buttonComp, "script.alex_bedroom_sunrise", "Sunrise");
            compare(findChild(b, "nameLabel").text, "Sunrise");
            var circle = findChild(b, "circle");
            mouseClick(circle, circle.width / 2, circle.height / 2);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].service, "alex_bedroom_sunrise");
        }

        function test_chip_toggles_and_turns_white_when_on() {
            var c = make(chipComp, "input_boolean.privacy_alex", "Privacy");
            verify(!c.active);
            mouseClick(c, c.width / 2, c.height / 2);
            compare(ha.calls[0].domain, "homeassistant");
            ha.setEntity("input_boolean.privacy_alex", "on", {});
            verify(c.active);
        }

        function test_unavailable_round_button_and_chip_say_unavailable() {
            ha.setEntity("input_boolean.privacy_alex", "unavailable", {});
            var b = make(buttonComp, "input_boolean.privacy_alex", "Privacy");
            compare(findChild(b, "nameLabel").text, "Unavailable");
            var circle = findChild(b, "circle");
            mouseClick(circle, circle.width / 2, circle.height / 2);
            var c = make(chipComp, "input_boolean.privacy_alex", "Privacy");
            compare(findChild(c, "nameLabel").text, "Unavailable");
            mouseClick(c, c.width / 2, c.height / 2);
            wait(100);
            compare(ha.calls.length, 0);
        }
    }
}
