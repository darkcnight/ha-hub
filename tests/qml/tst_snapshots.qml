import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import "../../contents/ui/frosted" as Frosted
import "fixtures.js" as Fixtures

Rectangle {
    id: root
    width: Kirigami.Units.gridUnit * 22
    height: Kirigami.Units.gridUnit * 27
    gradient: Gradient {
        GradientStop { position: 0; color: "#2b3a55" }
        GradientStop { position: 1; color: "#141821" }
    }

    MockHaManager { id: ha }
    Frosted.FrostedView {
        id: view
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing * 1.5
        haManager: ha
        favoriteEntities: Fixtures.PANEL_FAVOURITES
    }

    TestCase {
        name: "Snapshots"
        when: windowShown

        function test_save_each_style() {
            Fixtures.bedroom(ha);
            Fixtures.studyFan(ha);
            [1, 2].forEach(function (style) {
                view.layoutStyle = style;
                waitForRendering(root);
                var done = false;
                root.grabToImage(function (result) {
                    result.saveToFile("build/snapshots/style-" + style + ".png");
                    done = true;
                });
                tryVerify(function () { return done; }, 3000);
            });
        }
    }
}
