import QtQuick
import QtTest
import "../../contents/ui/doorbell" as Doorbell
import "../../contents/ui/frosted" as Frosted
import "../../contents/ui/theme" as Theme
import org.kde.kirigami as Kirigami
import "../../contents/ui/frosted/brightness.js" as Bright
import "util.js" as Util

Item {
    id: root
    width: 400
    height: 600

    MockHaManager { id: ha }

    Component {
        id: ctlComp
        Doorbell.DoorbellController {
            haManager: ha
            cameraEntity: "camera.door"
            personEntity: "binary_sensor.door_person"
            visitorEntity: "binary_sensor.door_button"
            privacyEntity: "input_boolean.door_privacy"
            popupEnabled: true
            closeDelay: 0
        }
    }
    Component { id: viewComp; Doorbell.DoorbellView { width: 320; height: 180 } }
    Component { id: tilesComp; Frosted.TilesLayout { width: 380 } }
    Component { id: ccComp; Frosted.ControlCentreLayout { width: 380 } }
    Component { id: actionComp; Frosted.ActionButton { iconName: "camera-web-symbolic"; label: "Door" } }
    Component { id: pageComp; Doorbell.DoorbellPage { width: 380; height: 500 } }
    SignalSpy { id: chimeSpy; signalName: "chimeRequested" }

    TestCase {
        name: "Doorbell"
        when: windowShown

        function init() {
            ha.reset();
            ha.setEntity("camera.door", "idle", { entity_picture: "" });
            ha.setEntity("binary_sensor.door_person", "off", {});
            ha.setEntity("binary_sensor.door_button", "off", {});
            ha.setEntity("input_boolean.door_privacy", "off", {});
        }

        function test_nothing_happens_until_set_up() {
            var c = createTemporaryObject(ctlComp, root, { cameraEntity: "", popupEnabled: false });
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(!c.configured);
            verify(!c.popupWanted);
            c.cameraEntity = "camera.door";
            verify(!c.popupWanted);   // pop-up still switched off
        }

        function test_opens_for_a_person_and_closes_after_the_delay() {
            var c = createTemporaryObject(ctlComp, root, { closeDelay: 1 });
            verify(!c.popupWanted);
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(c.popupWanted);
            verify(!c.rang);
            ha.setEntity("binary_sensor.door_person", "off", {});
            verify(c.popupWanted);          // stays for the delay
            tryCompare(c, "popupWanted", false, 3000);
            verify(!c.eventActive);
        }

        function test_button_press_opens_and_is_remembered_as_a_ring() {
            var c = createTemporaryObject(ctlComp, root, { closeDelay: 1 });
            ha.setEntity("binary_sensor.door_button", "on", {});
            verify(c.popupWanted);
            verify(c.rang);
            ha.setEntity("binary_sensor.door_button", "off", {});
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(c.rang);                 // same visit
        }

        function test_dismissed_visit_does_not_pop_again() {
            var c = createTemporaryObject(ctlComp, root, { closeDelay: 1 });
            ha.setEntity("binary_sensor.door_person", "on", {});
            c.dismiss();
            verify(!c.popupWanted);
            // The sensor flickers inside the delay: still the same visit.
            ha.setEntity("binary_sensor.door_person", "off", {});
            ha.setEntity("binary_sensor.door_person", "on", {});
            ha.setEntity("binary_sensor.door_button", "on", {});
            verify(!c.popupWanted);
            ha.setEntity("binary_sensor.door_person", "off", {});
            ha.setEntity("binary_sensor.door_button", "off", {});
            tryCompare(c, "eventActive", false, 3000);
            // A new visit pops again.
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(c.popupWanted);
        }

        function test_privacy_closes_and_keeps_it_closed() {
            var c = createTemporaryObject(ctlComp, root, { closeDelay: 1 });
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(c.popupWanted);
            ha.setEntity("input_boolean.door_privacy", "on", {});
            verify(!c.popupWanted);
            ha.setEntity("input_boolean.door_privacy", "off", {});
            verify(!c.popupWanted);         // not again for this visit
        }

        function test_privacy_blocks_a_new_visit() {
            var c = createTemporaryObject(ctlComp, root, {});
            ha.setEntity("input_boolean.door_privacy", "on", {});
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(!c.popupWanted);
        }

        function test_fullscreen_hides_it_and_it_returns_after() {
            var c = createTemporaryObject(ctlComp, root, { fullscreenActive: true, sound: true });
            chimeSpy.target = c;
            chimeSpy.clear();
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(!c.popupWanted);
            compare(chimeSpy.count, 0);     // silent too
            c.fullscreenActive = false;
            verify(c.popupWanted);
            compare(chimeSpy.count, 1);
            c.fullscreenActive = true;
            c.fullscreenActive = false;
            compare(chimeSpy.count, 1);     // one chime per visit
        }

        function test_no_chime_when_sound_is_off() {
            var c = createTemporaryObject(ctlComp, root, {});
            chimeSpy.target = c;
            chimeSpy.clear();
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(c.popupWanted);
            compare(chimeSpy.count, 0);
        }

        function test_disconnect_ends_the_visit() {
            var c = createTemporaryObject(ctlComp, root, {});
            ha.setEntity("binary_sensor.door_person", "on", {});
            verify(c.popupWanted);
            ha.isConnected = false;
            tryCompare(c, "popupWanted", false, 2000);
            ha.isConnected = true;
        }

        function test_view_shows_nothing_in_privacy_or_when_inactive() {
            var c = createTemporaryObject(ctlComp, root, {});
            var v = createTemporaryObject(viewComp, root, { controller: c, active: false });
            verify(!v.live);
            compare(v.showing, "");
            v.active = true;
            verify(v.live);
            ha.setEntity("input_boolean.door_privacy", "on", {});
            verify(!v.live);
            compare(v.showing, "");
            compare(findChild(v, "placeholderText").text, "Privacy mode is on");
        }

        function test_door_button_joins_the_round_row() {
            ha.setEntity("script.a", "off", { friendly_name: "A" });
            ha.setEntity("input_boolean.b", "off", { friendly_name: "B" });
            var groups = Bright.groupFavourites(["script.a", "input_boolean.b"]);
            var t = createTemporaryObject(tilesComp, root, { haManager: ha, groups: groups, showDoorbell: true });
            var round = Util.findAll(t, "roundButton");
            var door = findChild(t, "doorbellButton");
            verify(door !== null);
            compare(door.mapToItem(t, 0, 0).y, round[0].mapToItem(t, 0, 0).y);
            compare(findChild(door, "circle").width, findChild(round[0], "circle").width);
            var plain = createTemporaryObject(tilesComp, root, { haManager: ha, groups: groups });
            compare(findChild(plain, "doorbellButton"), null);
            var cc = createTemporaryObject(ccComp, root, { haManager: ha, groups: groups, showDoorbell: true });
            var ccDoor = findChild(cc, "doorbellButton");
            verify(ccDoor.visible);
            compare(ccDoor.mapToItem(cc, 0, 0).y, Util.findAll(cc, "roundButton")[0].mapToItem(cc, 0, 0).y);
        }

        function cleanup() { Theme.Skin.appearance = 0; }

        function same(a, b) { return String(a) === String(b); }

        function test_door_button_follows_the_appearance() {
            var b = createTemporaryObject(actionComp, root, {});
            var circle = findChild(b, "circle");
            compare(circle.radius, circle.width / 2);          // Default: a circle, thin border
            compare(circle.border.width, 1);
            Theme.Skin.appearance = 1;
            compare(circle.radius, Theme.Skin.keyRadius);      // Retro: a square outlined key
            compare(circle.border.width, 2);
            verify(same(circle.border.color, Theme.Skin.line));
            b.active = true;
            tryVerify(function () { return same(circle.color, Theme.Skin.pinkSoft); });
        }

        function test_door_page_and_picture_follow_the_appearance() {
            var c = createTemporaryObject(ctlComp, root, {});
            var p = createTemporaryObject(pageComp, root, { controller: c });
            var bar = findChild(p, "glassHeader");
            var outline = findChild(p, "retroOutline");
            verify(bar !== null && outline !== null);
            compare(bar.radius, Kirigami.Units.gridUnit);
            compare(bar.border.width, 1);
            verify(!bar.gradient);
            verify(!outline.visible);
            var plainText = String(findChild(p, "presenceLabel").Kirigami.Theme.textColor);
            Theme.Skin.appearance = 1;
            compare(bar.radius, Theme.Skin.keyRadius);
            compare(bar.border.width, 2);
            verify(!!bar.gradient);                             // title bar
            verify(outline.visible);
            verify(same(findChild(p, "presenceLabel").Kirigami.Theme.textColor, Theme.Skin.barText));
            Theme.Skin.appearance = 0;                          // and back, with nothing left behind
            verify(!bar.gradient);
            compare(String(findChild(p, "presenceLabel").Kirigami.Theme.textColor), plainText);
        }
    }
}
