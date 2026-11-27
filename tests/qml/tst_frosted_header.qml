import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted

Item {
    id: root
    width: 400
    height: 200

    Component { id: headerComp; Frosted.FrostedHeader { width: 380 } }
    Component { id: spyComp; SignalSpy { signalName: "configureRequested" } }

    TestCase {
        name: "FrostedHeader"
        when: windowShown

        function make(props) { return createTemporaryObject(headerComp, root, props); }

        function test_greeting_shows() {
            var h = make({ greeting: "Good night, Alex", subtitle: "Home • Connected", connected: true });
            compare(findChild(h, "greetingLabel").text, "Good night, Alex");
            compare(findChild(h, "subtitleLabel").text, "Home • Connected");
        }

        function test_configure_click_emits() {
            var h = make({ greeting: "Hi", connected: true });
            var spy = createTemporaryObject(spyComp, root, { target: h });
            mouseClick(findChild(h, "configureButton"));
            compare(spy.count, 1);
        }

        function test_offline_icon_only_when_disconnected() {
            var h = make({ greeting: "Home Assistant", subtitle: "Disconnected", connected: false });
            var icon = findChild(h, "offlineIcon");
            verify(icon.visible);
            h.connected = true;
            verify(!icon.visible);
        }
    }
}
