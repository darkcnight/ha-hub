import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted

Item {
    id: root
    width: 300
    height: 300

    MockHaManager { id: ha }

    Frosted.RingDial {
        id: dial
        width: 240
        height: 240
        haManager: ha
        lightIds: ["light.a", "light.b", "light.c"]
    }
    SignalSpy { id: detailsSpy; target: dial; signalName: "detailsRequested" }

    TestCase {
        name: "RingDial"
        when: windowShown

        function init() {
            ha.reset();
            var modes = ["color_temp"];
            ha.setEntity("light.a", "on", { brightness: 128, supported_color_modes: modes });
            ha.setEntity("light.b", "on", { brightness: 64, supported_color_modes: modes });
            ha.setEntity("light.c", "off", { supported_color_modes: modes });
            dial.controllers.forEach(function (c) { c.cancel(); });
            detailsSpy.clear();
        }

        function at(deg, r) {
            var g = dial.geometry;
            var radius = r === undefined ? g.radius : r;
            return { x: g.cx + radius * Math.cos(deg * Math.PI / 180), y: g.cy + radius * Math.sin(deg * Math.PI / 180) };
        }

        function mid(i) {
            return (dial.segments[i].start + dial.segments[i].end) / 2;
        }

        function test_three_controllers_and_average() {
            compare(dial.controllers.length, 3);
            compare(dial.averagePct, 25);
            verify(dial.anyOn);
            compare(findChild(dial, "centrePct").text, "25%");
        }

        function test_tap_arc_toggles_that_light() {
            var p = at(mid(1));
            mouseClick(dial, p.x, p.y);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].service, "toggle");
            compare(ha.calls[0].entityId, "light.b");
        }

        function test_wheel_over_arc_changes_only_that_light() {
            var p = at(mid(0));
            mouseWheel(dial, p.x, p.y, 0, 120);
            tryVerify(function () { return ha.calls.length === 1; }, 2000);
            compare(ha.calls[0].entityId, "light.a");
            compare(ha.calls[0].data.brightness_pct, 55);
        }

        function test_wheel_over_centre_steps_every_light() {
            mouseWheel(dial, dial.geometry.cx, dial.geometry.cy, 0, 120);
            tryVerify(function () { return ha.calls.length === 3; }, 2000);
            var byId = {};
            ha.calls.forEach(function (c) { byId[c.entityId] = c.data.brightness_pct; });
            compare(byId["light.a"], 55);
            compare(byId["light.b"], 30);
            compare(byId["light.c"], 5);
        }

        function test_tap_centre_turns_all_on_when_any_is_off() {
            mouseClick(dial, dial.geometry.cx, dial.geometry.cy);
            compare(ha.calls.length, 3);
            ha.calls.forEach(function (c) { compare(c.service, "turn_on"); });
        }

        function test_tap_centre_turns_all_off_when_all_on() {
            ha.setEntity("light.c", "on", { brightness: 255, supported_color_modes: ["color_temp"] });
            mouseClick(dial, dial.geometry.cx, dial.geometry.cy);
            compare(ha.calls.length, 3);
            ha.calls.forEach(function (c) { compare(c.service, "turn_off"); });
        }

        function test_right_click_arc_opens_details() {
            var p = at(mid(2));
            mouseClick(dial, p.x, p.y, Qt.RightButton);
            compare(detailsSpy.count, 1);
            compare(detailsSpy.signalArguments[0][0], "light.c");
        }

        function test_drag_along_arc_sets_brightness() {
            var s = dial.segments[0];
            var start = at(s.start + 5);
            mousePress(dial, start.x, start.y);
            [s.start + 20, s.start + 35, mid(0)].forEach(function (deg) {
                var p = at(deg);
                mouseMove(dial, p.x, p.y);
            });
            var end = at(mid(0));
            mouseRelease(dial, end.x, end.y);
            var last = ha.calls[ha.calls.length - 1];
            compare(last.entityId, "light.a");
            compare(last.data.brightness_pct, 50);
        }

        function test_gap_does_nothing() {
            var gapDeg = (dial.segments[0].end + dial.segments[1].start) / 2;
            var p = at(gapDeg);
            mouseClick(dial, p.x, p.y);
            compare(ha.calls.length, 0);
        }

        function test_missing_light_is_excluded_from_all_actions() {
            dial.lightIds = ["light.a", "light.b", "light.gone"];
            ha.setEntity("light.b", "on", { brightness: 128, supported_color_modes: ["color_temp"] });
            tryCompare(dial.controllers, "length", 3);
            compare(dial.averagePct, 50);
            mouseClick(dial, dial.geometry.cx, dial.geometry.cy);
            compare(ha.calls.length, 2);
            ha.calls.forEach(function (c) { compare(c.service, "turn_off"); verify(c.entityId !== "light.gone"); });
            var labels = [];
            for (var i = 0; i < 3; i++) labels.push(findLabel(i));
            verify(labels.indexOf("Unavailable") >= 0);
            dial.lightIds = ["light.a", "light.b", "light.c"];
        }

        function findLabel(i) {
            var found = "";
            (function walk(item) {
                for (var k = 0; k < item.children.length; k++) {
                    var c = item.children[k];
                    if (c.text === "Unavailable") found = "Unavailable";
                    walk(c);
                }
            })(dial);
            return found;
        }
    }
}
