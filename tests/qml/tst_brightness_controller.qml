import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted

Item {
    width: 100
    height: 100

    MockHaManager { id: ha }

    Frosted.BrightnessController {
        id: ctl
        haManager: ha
        entityId: "light.desk"
        debounceMs: 50
        pendingTimeoutMs: 200
    }

    TestCase {
        name: "BrightnessController"

        function init() {
            ha.reset();
            ha.setEntity("light.desk", "on", { brightness: 128, supported_color_modes: ["color_temp"] });
            ctl.cancel();
        }

        function test_display_follows_ha() {
            compare(ctl.displayPct, 50);
            verify(ctl.dimmable);
            verify(ctl.displayOn);
        }

        function test_scroll_sends_one_debounced_call() {
            ctl.scroll(120);
            ctl.scroll(120);
            ctl.scroll(120);
            compare(ctl.displayPct, 65);
            compare(ha.calls.length, 0);
            tryVerify(function () { return ha.calls.length === 1; }, 1000);
            compare(ha.calls[0].domain, "light");
            compare(ha.calls[0].service, "turn_on");
            compare(ha.calls[0].entityId, "light.desk");
            compare(ha.calls[0].data.brightness_pct, 65);
            wait(150);
            compare(ha.calls.length, 1);
        }

        function test_partial_wheel_deltas_add_up() {
            ctl.scroll(60);
            compare(ctl.displayPct, 50);
            ctl.scroll(60);
            compare(ctl.displayPct, 55);
        }

        function test_scrolling_to_zero_turns_off() {
            ha.setEntity("light.desk", "on", { brightness: 13, supported_color_modes: ["color_temp"] });
            ctl.scroll(-120);
            compare(ctl.displayPct, 0);
            tryVerify(function () { return ha.calls.length === 1; }, 1000);
            compare(ha.calls[0].service, "turn_off");
        }

        function test_scrolling_up_from_off_starts_at_five() {
            ha.setEntity("light.desk", "off", { supported_color_modes: ["color_temp"] });
            ctl.scroll(120);
            tryVerify(function () { return ha.calls.length === 1; }, 1000);
            compare(ha.calls[0].service, "turn_on");
            compare(ha.calls[0].data.brightness_pct, 5);
        }

        function test_non_dimmable_ignores_scroll_and_drag() {
            ha.setEntity("light.desk", "on", { supported_color_modes: ["onoff"] });
            ctl.scroll(120);
            ctl.setFromFraction(0.3, true);
            wait(150);
            compare(ha.calls.length, 0);
            compare(ctl.displayPct, 100);
        }

        function test_final_drag_sends_at_once() {
            ctl.setFromFraction(0.3, true);
            compare(ha.calls.length, 1);
            compare(ha.calls[0].data.brightness_pct, 30);
        }

        function test_drag_is_throttled() {
            ctl.setFromFraction(0.2, false);
            ctl.setFromFraction(0.4, false);
            tryVerify(function () { return ha.calls.length === 1; }, 1000);
            compare(ha.calls[0].data.brightness_pct, 40);
        }

        function test_pending_clears_when_ha_matches() {
            ctl.scroll(120);
            tryVerify(function () { return ha.calls.length === 1; }, 1000);
            compare(ctl.pendingPct, 55);
            ha.setEntity("light.desk", "on", { brightness: 140, supported_color_modes: ["color_temp"] });
            compare(ctl.pendingPct, -1);
            compare(ctl.displayPct, 55);
        }

        function test_pending_expires_back_to_ha_value() {
            ctl.scroll(120);
            tryVerify(function () { return ha.calls.length === 1; }, 1000);
            tryCompare(ctl, "pendingPct", -1, 1000);
            compare(ctl.displayPct, 50);
        }

        function test_toggle_and_unavailable() {
            ctl.toggle();
            compare(ha.calls.length, 1);
            compare(ha.calls[0].service, "toggle");
            ha.setEntity("light.desk", "unavailable", {});
            verify(!ctl.available);
            ctl.toggle();
            ctl.scroll(120);
            wait(150);
            compare(ha.calls.length, 1);
        }
    }
}
