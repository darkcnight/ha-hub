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
    property bool showDoorbell: false
    property bool doorbellActive: false
    property string doorbellLabel: ""
    signal doorbellRequested()

    readonly property int perRow: 4
    // The door camera button joins the round buttons; that row then holds five.
    readonly property int buttonsPerRow: showDoorbell ? 5 : 4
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
        visible: cc.buttonIds.length > 0 || cc.showDoorbell
        Layout.fillWidth: true
        columns: cc.buttonsPerRow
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

        ActionButton {
            objectName: "doorbellButton"
            visible: cc.showDoorbell
            Layout.fillWidth: true
            Layout.preferredWidth: Kirigami.Units.gridUnit * 4
            iconName: "camera-web-symbolic"
            label: cc.doorbellLabel
            active: cc.doorbellActive
            onClicked: cc.doorbellRequested()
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
