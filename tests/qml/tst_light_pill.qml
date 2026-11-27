import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted

Item {
    id: root
    width: 300
    height: 400

    MockHaManager { id: ha }
    Component { id: pillComp; Frosted.LightPill { width: 70; height: 220 } }
    Component { id: spyComp; SignalSpy { signalName: "detailsRequested" } }

    TestCase {
        name: "LightPill"
        when: windowShown

        function init() {
            ha.reset();
            ha.setEntity("light.desk", "on", { friendly_name: "Desk Lamp", brightness: 128, supported_color_modes: ["color_temp"] });
        }

        function make() {
            return createTemporaryObject(pillComp, root, { haManager: ha, entityId: "light.desk", label: "Desk" });
        }

        function test_fill_and_labels_follow_brightness() {
            var p = make();
            var body = findChild(p, "body");
            tryCompare(findChild(p, "fill"), "height", body.height * 0.5);
            compare(findChild(p, "pctLabel").text, "50%");
            compare(findChild(p, "nameLabel").text, "Desk");
        }

        function test_scroll_changes_brightness() {
            var p = make();
            var body = findChild(p, "body");
            mouseWheel(body, body.width / 2, body.height / 2, 0, -240);
            compare(findChild(p, "pctLabel").text, "40%");
            tryVerify(function () { return ha.calls.length === 1; }, 2000);
            compare(ha.calls[0].data.brightness_pct, 40);
        }

        function test_drag_sets_brightness_from_position() {
            var p = make();
            var body = findChild(p, "body");
            var x = body.width / 2;
            mousePress(body, x, body.height - 10);
            mouseMove(body, x, body.height / 2);
            mouseMove(body, x, body.height * 0.2);
            mouseRelease(body, x, body.height * 0.2);
            var last = ha.calls[ha.calls.length - 1];
            compare(last.service, "turn_on");
            compare(last.data.brightness_pct, 80);
        }

        function test_tap_toggles() {
            var p = make();
            var body = findChild(p, "body");
            mouseClick(body, body.width / 2, body.height / 2);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].service, "toggle");
        }

        function test_right_click_opens_details() {
            var p = make();
            var spy = createTemporaryObject(spyComp, root, { target: p });
            var body = findChild(p, "body");
            mouseClick(body, body.width / 2, body.height / 2, Qt.RightButton);
            compare(spy.count, 1);
            compare(spy.signalArguments[0][0], "light.desk");
        }

        function test_off_shows_off_with_empty_fill() {
            ha.setEntity("light.desk", "off", { supported_color_modes: ["color_temp"] });
            var p = make();
            compare(findChild(p, "pctLabel").text, "Off");
            tryCompare(findChild(p, "fill"), "height", 0);
        }

        function test_hidden_label() {
            var p = createTemporaryObject(pillComp, root, { haManager: ha, entityId: "light.desk", showLabel: false });
            verify(!findChild(p, "nameLabel").visible);
        }

        function test_missing_entity_is_unavailable_and_ignores_input() {
            var p = createTemporaryObject(pillComp, root, { haManager: ha, entityId: "light.nope", label: "Ghost" });
            var body = findChild(p, "body");
            compare(findChild(p, "pctLabel").text, "Unavailable");
            compare(p.opacity, 0.45);
            mouseClick(body, body.width / 2, body.height / 2);
            mouseWheel(body, body.width / 2, body.height / 2, 0, -240);
            mousePress(body, body.width / 2, body.height - 10);
            mouseMove(body, body.width / 2, body.height * 0.2);
            mouseRelease(body, body.width / 2, body.height * 0.2);
            wait(400);
            compare(ha.calls.length, 0);
        }
    }
}
