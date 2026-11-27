import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "brightness.js" as Bright

// iOS Control Centre style: rows of light pills, a fan tile per fan, round buttons
// for toggles and actions (favourites order), then plain tiles for anything else.
ColumnLayout {
    id: cc
    objectName: "controlCentreLayout"

    property var haManager: null
    property var groups: ({})
    property var labels: ({})
    property var strings: ({})
    signal detailsRequested(string entityId)

    readonly property int perRow: 4
    readonly property var buttonIds: groups.small || []

    spacing: Kirigami.Units.largeSpacing

    Repeater {
        model: Bright.chunk(cc.groups.lights || [], cc.perRow)

        delegate: RowLayout {
            id: pillRow
            required property var modelData
            Layout.alignment: Qt.AlignHCenter
            spacing: Kirigami.Units.largeSpacing

            Repeater {
                model: pillRow.modelData

                delegate: LightPill {
                    required property var modelData
                    haManager: cc.haManager
                    entityId: modelData
                    label: cc.labels[modelData] || ""
                    strings: cc.strings
                    onDetailsRequested: function (id) { cc.detailsRequested(id); }
                }
            }
        }
    }

    Repeater {
        model: cc.groups.fans || []

        delegate: FanTile {
            required property var modelData
            Layout.fillWidth: true
            haManager: cc.haManager
            entityId: modelData
            lightId: (cc.groups.fanLights || {})[modelData] || ""
            label: cc.labels[modelData] || ""
            strings: cc.strings
            onDetailsRequested: function (id) { cc.detailsRequested(id); }
        }
    }

    Repeater {
        model: cc.groups.climate || []

        delegate: ClimateTile {
            required property var modelData
            Layout.fillWidth: true
            haManager: cc.haManager
            entityId: modelData
            label: cc.labels[modelData] || ""
            strings: cc.strings
            onDetailsRequested: function (id) { cc.detailsRequested(id); }
        }
    }

    GridLayout {
        visible: cc.buttonIds.length > 0
        Layout.fillWidth: true
        columns: cc.perRow
        columnSpacing: 0
        rowSpacing: Kirigami.Units.largeSpacing

        Repeater {
            model: cc.buttonIds

            delegate: RoundButton {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredWidth: Kirigami.Units.gridUnit * 4
                haManager: cc.haManager
                entityId: modelData
                label: cc.labels[modelData] || ""
                strings: cc.strings
                onDetailsRequested: function (id) { cc.detailsRequested(id); }
            }
        }
    }

    TilesLayout {
        visible: (cc.groups.other || []).length > 0
        Layout.fillWidth: true
        haManager: cc.haManager
        groups: ({ other: cc.groups.other || [] })
        order: ["other"]
        labels: cc.labels
        strings: cc.strings
        onDetailsRequested: function (id) { cc.detailsRequested(id); }
    }
}
