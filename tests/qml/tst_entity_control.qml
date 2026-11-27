import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted

Item {
    MockHaManager { id: ha }
    Frosted.EntityControl {
        id: ec
        haManager: ha
        strings: ({ on: "On", off: "Off", unavailable: "Unavailable", run: "Run", running: "Running" })
    }

    TestCase {
        name: "EntityControl"

        function init() {
            ha.reset();
            ec.entityId = "";
        }

        function test_light_tap_toggles() {
            ha.setEntity("light.a", "on", { brightness: 128 });
            ec.entityId = "light.a";
            compare(ec.group, "lights");
            verify(ec.activate());
            compare(ha.calls[0].domain, "light");
            compare(ha.calls[0].service, "toggle");
        }

        function test_input_boolean_tap_uses_homeassistant_toggle() {
            ha.setEntity("input_boolean.p", "off", { friendly_name: "Privacy Alex" });
            ec.entityId = "input_boolean.p";
            verify(ec.activate());
            compare(ha.calls[0].domain, "homeassistant");
            compare(ha.calls[0].entityId, "input_boolean.p");
            compare(ec.name, "Privacy Alex");
        }

        function test_script_tap_runs_the_script() {
            ha.setEntity("script.alex_bedroom_sunrise", "off", {});
            ec.entityId = "script.alex_bedroom_sunrise";
            verify(ec.activate());
            compare(ha.calls[0].domain, "script");
            compare(ha.calls[0].service, "alex_bedroom_sunrise");
        }

        function test_sensor_tap_is_not_handled() {
            ha.setEntity("sensor.t", "21", { unit_of_measurement: "°C" });
            ec.entityId = "sensor.t";
            verify(!ec.activate());
            compare(ha.calls.length, 0);
            compare(ec.stateText, "21 °C");
        }

        function test_state_text_follows_updates() {
            ha.setEntity("input_boolean.p", "off", { friendly_name: "Privacy Alex" });
            ec.entityId = "input_boolean.p";
            compare(ec.stateText, "Off");
            compare(ec.iconName, "view-visible-symbolic");
            ha.setEntity("input_boolean.p", "on", { friendly_name: "Privacy Alex" });
            compare(ec.stateText, "On");
            compare(ec.iconName, "view-private-symbolic");
        }

        function test_unavailable_swallows_the_tap() {
            ha.setEntity("light.a", "unavailable", {});
            ec.entityId = "light.a";
            verify(!ec.available);
            verify(ec.activate());
            compare(ha.calls.length, 0);
        }
    }
}
