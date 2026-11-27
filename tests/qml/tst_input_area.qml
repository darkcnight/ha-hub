import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted

Item {
    id: root
    width: 200
    height: 400

    Frosted.InputArea { id: area; x: 0; y: 0; width: 200; height: 200 }

    Flickable {
        id: flick
        x: 0
        y: 200
        width: 200
        height: 200
        contentWidth: 200
        contentHeight: 1000
        Frosted.InputArea { id: flickArea; width: 200; height: 1000 }
    }
    SignalSpy { id: flickWheelSpy; target: flickArea; signalName: "wheelMoved" }
    SignalSpy { id: tapSpy; target: area; signalName: "tapped" }
    SignalSpy { id: detailsSpy; target: area; signalName: "detailsRequested" }
    SignalSpy { id: wheelSpy; target: area; signalName: "wheelMoved" }
    SignalSpy { id: dragSpy; target: area; signalName: "dragMoved" }

    TestCase {
        name: "InputArea"
        when: windowShown

        function test_hover_lightens_slightly() {
            var glow = findChild(area, "hoverHighlight");
            mouseMove(root, 300, 300);
            tryCompare(glow, "opacity", 0);
            mouseMove(area, 50, 50);
            tryCompare(glow, "opacity", 0.07);
            mouseMove(root, 300, 300);
            tryCompare(glow, "opacity", 0);
        }

        function init() {
            area.enabledInput = true;
            area.wheelEnabled = true;
            area.dragEnabled = true;
            tapSpy.clear();
            detailsSpy.clear();
            wheelSpy.clear();
            dragSpy.clear();
        }

        function test_left_click_taps_with_position() {
            mouseClick(area, 50, 60);
            compare(tapSpy.count, 1);
            compare(tapSpy.signalArguments[0][0], 50);
            compare(tapSpy.signalArguments[0][1], 60);
            compare(detailsSpy.count, 0);
        }

        function test_right_click_asks_for_details() {
            mouseClick(area, 50, 60, Qt.RightButton);
            compare(detailsSpy.count, 1);
            compare(tapSpy.count, 0);
        }

        function test_long_press_asks_for_details_without_tapping() {
            mousePress(area, 50, 60);
            wait(700);
            mouseRelease(area, 50, 60);
            compare(detailsSpy.count, 1);
            compare(tapSpy.count, 0);
        }

        function test_drag_reports_moves_then_final_and_does_not_tap() {
            mousePress(area, 100, 150);
            mouseMove(area, 100, 120);
            mouseMove(area, 100, 80);
            mouseRelease(area, 100, 80);
            verify(dragSpy.count >= 2);
            var last = dragSpy.signalArguments[dragSpy.count - 1];
            compare(last[1], 80);
            compare(last[2], true);
            compare(tapSpy.count, 0);
        }

        function test_wheel() {
            mouseWheel(area, 40, 40, 0, 120);
            compare(wheelSpy.count, 1);
            compare(wheelSpy.signalArguments[0][0], 120);
        }

        function test_wheel_disabled_is_ignored() {
            area.wheelEnabled = false;
            mouseWheel(area, 40, 40, 0, 120);
            compare(wheelSpy.count, 0);
        }

        function test_disabled_ignores_everything() {
            area.enabledInput = false;
            mouseClick(area, 50, 60);
            mouseWheel(area, 40, 40, 0, 120);
            compare(tapSpy.count, 0);
            compare(wheelSpy.count, 0);
        }

        function test_wheel_disabled_passes_through_to_flickable() {
            flick.contentY = 0;
            flickWheelSpy.clear();
            flickArea.wheelEnabled = false;
            mouseWheel(flickArea, 50, 50, 0, -120);
            tryVerify(function () { return flick.contentY > 0; });
            compare(flickWheelSpy.count, 0);
        }

        function test_wheel_enabled_is_consumed_and_flickable_stays() {
            flick.contentY = 0;
            flickWheelSpy.clear();
            flickArea.wheelEnabled = true;
            mouseWheel(flickArea, 50, 50, 0, -120);
            compare(flickWheelSpy.count, 1);
            wait(300);
            compare(flick.contentY, 0);
            flickArea.wheelEnabled = false;
        }
    }
}
