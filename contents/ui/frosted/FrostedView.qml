import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// Main popup view for the frosted styles: 1 Control Centre, 2 Tiles.
// Style 3 (Ring) is archived in archive/ring/; a saved 3 renders Tiles.
// Same inputs and signals as views/DeviceListView.qml so FullRepresentation can swap them.
Item {
    id: view

    property var haManager: null
    property string favoriteEntities: ""
    property int layoutStyle: 1
    signal configureRequested()
    signal openDetailsRequested(string entId)
    // Door camera button, at the end of the round-button row.
    property bool showDoorbell: false
    property bool doorbellActive: false
    signal doorbellRequested()

    // i18n only exists inside plasmashell; tests run without it.
    function tr(text) {
        return typeof i18n === "function" ? i18n(text) : text;
    }

    readonly property var strings: ({
        on: tr("On"), off: tr("Off"), unavailable: tr("Unavailable"),
        run: tr("Run"), running: tr("Running"), speed: tr("Speed"),
        doorCamera: tr("Door camera")
    })
    readonly property var ids: Bright.parseFavourites(favoriteEntities)
    readonly property var groups: Bright.groupFavourites(ids)
    readonly property var naming: {
        var rev = haManager ? haManager.entitiesRevision : 0;
        var ha = haManager;
        return Bright.labelsByGroup(groups, function (id) {
            var e = ha ? ha.getEntity(id) : null;
            return e && e.attributes && e.attributes.friendly_name ? e.attributes.friendly_name : id;
        });
    }
    readonly property int effectiveStyle: {
        return layoutStyle === 1 ? 1 : 2;
    }
    property alias layoutItem: loader.item
    // Height that shows every tile without scrolling.
    readonly property real naturalHeight: (loader.item ? loader.item.implicitHeight + Skin.shadowRoom : 0) + Kirigami.Units.smallSpacing * 2

    ColumnLayout {
        objectName: "emptyState"
        visible: view.ids.length === 0 && !view.showDoorbell
        anchors.centerIn: parent
        width: parent.width * 0.85
        spacing: Kirigami.Units.mediumSpacing

        Kirigami.Icon {
            source: "starred-symbolic"
            implicitWidth: Kirigami.Units.iconSizes.huge
            implicitHeight: Kirigami.Units.iconSizes.huge
            color: Kirigami.Theme.disabledTextColor
            Layout.alignment: Qt.AlignHCenter
        }

        PlasmaComponents3.Label {
            text: view.tr("No favorite devices")
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        PlasmaComponents3.Label {
            text: view.tr("Open settings to add devices to favorites.")
            wrapMode: Text.WordWrap
            color: Kirigami.Theme.disabledTextColor
            horizontalAlignment: Text.AlignHCenter
            Layout.fillWidth: true
        }

        PlasmaComponents3.Button {
            objectName: "openSettingsButton"
            text: view.tr("Open Settings")
            icon.name: "configure"
            highlighted: true
            Layout.alignment: Qt.AlignHCenter
            onClicked: view.configureRequested()
        }
    }

    Flickable {
        id: flick
        visible: view.ids.length > 0 || view.showDoorbell
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        clip: true
        contentWidth: width
        contentHeight: loader.item ? loader.item.implicitHeight + Skin.shadowRoom : 0
        boundsBehavior: Flickable.StopAtBounds

        Loader {
            id: loader
            width: flick.width - Skin.shadowRoom
            sourceComponent: view.effectiveStyle === 1 ? ccComp : tilesComp
        }
    }

    Component {
        id: ccComp
        ControlCentreLayout {
            haManager: view.haManager
            groups: view.groups
            labels: view.naming.labels
            strings: view.strings
            showDoorbell: view.showDoorbell
            doorbellActive: view.doorbellActive
            doorbellLabel: view.strings.doorCamera
            onDoorbellRequested: view.doorbellRequested()
            onDetailsRequested: function (id) { view.openDetailsRequested(id); }
        }
    }

    Component {
        id: tilesComp
        TilesLayout {
            haManager: view.haManager
            groups: view.groups
            labels: view.naming.labels
            strings: view.strings
            showDoorbell: view.showDoorbell
            doorbellActive: view.doorbellActive
            doorbellLabel: view.strings.doorCamera
            onDoorbellRequested: view.doorbellRequested()
            onDetailsRequested: function (id) { view.openDetailsRequested(id); }
        }
    }
}
