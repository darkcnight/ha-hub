import QtQuick
import QtTest
import "../../contents/ui/frosted" as Frosted
import "fixtures.js" as Fixtures
import "util.js" as Util

Item {
    id: root
    width: 400
    height: 500

    MockHaManager { id: ha }
    Component { id: viewComp; Frosted.FrostedView { anchors.fill: parent } }

    TestCase {
        name: "FrostedView"
        when: windowShown

        function init() {
            Fixtures.bedroom(ha);
        }

        function make(style, favourites) {
            return createTemporaryObject(viewComp, root, {
                haManager: ha,
                favoriteEntities: favourites === undefined ? Fixtures.BEDROOM_FAVOURITES : favourites,
                layoutStyle: style
            });
        }

        function test_control_centre() {
            var v = make(1);
            compare(v.effectiveStyle, 1);
            compare(v.layoutItem.objectName, "controlCentreLayout");
            compare(Util.findAll(v, "lightPill").length, 3);
            compare(Util.findAll(v, "roundButton").length, 4);
        }

        function test_tiles() {
            var v = make(2);
            compare(v.layoutItem.objectName, "tilesLayout");
            compare(Util.findAll(v, "glassTile").length, 3);
            compare(Util.findAll(v, "roundButton").length, 4);
        }

        function test_archived_ring_style_renders_tiles() {
            var v = make(3);
            compare(v.effectiveStyle, 2);
            compare(v.layoutItem.objectName, "tilesLayout");
        }

        function test_empty_favourites_show_empty_state() {
            var v = make(2, "[]");
            verify(findChild(v, "emptyState").visible);
            var spy = createTemporaryObject(spyComp, root, { target: v, signalName: "configureRequested" });
            var button = findChild(v, "openSettingsButton");
            mouseClick(button, button.width / 2, button.height / 2);
            compare(spy.count, 1);
        }

        function test_strings_fall_back_without_i18n() {
            var v = make(2);
            compare(v.strings.off, "Off");
            compare(v.naming.labels["light.alex_bedroom_downlights"], "Downlights");
        }

        function test_details_requests_are_forwarded() {
            var v = make(2);
            var spy = createTemporaryObject(spyComp, root, { target: v, signalName: "openDetailsRequested" });
            var tiles = Util.findAll(v, "glassTile");
            var tile = tiles[0];
            tryVerify(function () { return tiles[1].parent.x > tile.width; });   // Flow lays out after the first frame
            mouseClick(tile, 20, 20, Qt.RightButton);
            compare(spy.count, 1);
            compare(spy.signalArguments[0][0], "light.alex_bedroom_lights");
        }
    }

    Component { id: spyComp; SignalSpy {} }
}
