import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright

// Light ring: room title and toggle chips, the dial on glass that warms as the
// room brightens, action chips, then tiles for extra lights and anything else.
ColumnLayout {
    id: ringLayout
    objectName: "ringLayout"

    property var haManager: null
    property var groups: ({})
    property var labels: ({})
    property var strings: ({})
    property string title: ""
    property alias dial: dialItem
    signal detailsRequested(string entityId)

    readonly property var lights: groups.lights || []
    readonly property var ringLights: lights.slice(0, 4)
    readonly property var extraLights: lights.slice(4)

    spacing: Kirigami.Units.largeSpacing

    PlasmaComponents3.Label {
        objectName: "ringTitle"
        visible: text.length > 0
        Layout.fillWidth: true
        text: ringLayout.title
        elide: Text.ElideRight
        font.bold: true
        font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.4
    }

    Flow {
        visible: (ringLayout.groups.toggles || []).length > 0
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: ringLayout.groups.toggles || []
            delegate: GlassChip {
                required property var modelData
                haManager: ringLayout.haManager
                entityId: modelData
                label: ringLayout.labels[modelData] || ""
                strings: ringLayout.strings
                onDetailsRequested: function (id) { ringLayout.detailsRequested(id); }
            }
        }
    }

    GlassPanel {
        objectName: "dialPanel"
        Layout.fillWidth: true
        Layout.preferredHeight: Kirigami.Units.gridUnit * 13
        warmth: Bright.ringTint(dialItem.averagePct)

        RingDial {
            id: dialItem
            anchors.fill: parent
            anchors.margins: Kirigami.Units.smallSpacing
            haManager: ringLayout.haManager
            lightIds: ringLayout.ringLights
            labels: ringLayout.labels
            strings: ringLayout.strings
            onDetailsRequested: function (id) { ringLayout.detailsRequested(id); }
        }
    }

    Flow {
        visible: (ringLayout.groups.actions || []).length > 0
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Repeater {
            model: ringLayout.groups.actions || []
            delegate: GlassChip {
                required property var modelData
                haManager: ringLayout.haManager
                entityId: modelData
                label: ringLayout.labels[modelData] || ""
                strings: ringLayout.strings
                onDetailsRequested: function (id) { ringLayout.detailsRequested(id); }
            }
        }
    }

    TilesLayout {
        visible: ringLayout.extraLights.length + (ringLayout.groups.other || []).length > 0
        Layout.fillWidth: true
        haManager: ringLayout.haManager
        groups: ({ lights: ringLayout.extraLights, other: ringLayout.groups.other || [] })
        order: ["lights", "other"]
        labels: ringLayout.labels
        strings: ringLayout.strings
        onDetailsRequested: function (id) { ringLayout.detailsRequested(id); }
    }
}
