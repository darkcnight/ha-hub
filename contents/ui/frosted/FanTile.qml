import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright

// Full-width fan tile: tap the top row to toggle the fan, a speed button to set that
// speed, and the bulb (when the fan has a <fan>_light favourite) to work its light.
GlassPanel {
    id: fan
    objectName: "fanTile"

    property var haManager: null
    property string entityId: ""
    property string lightId: ""
    property string label: ""
    property var strings: ({})
    signal detailsRequested(string entityId)

    EntityControl { id: ec; haManager: fan.haManager; entityId: fan.entityId; strings: fan.strings }
    EntityControl { id: lc; haManager: fan.haManager; entityId: fan.lightId; strings: fan.strings }

    readonly property bool lightOn: lc.isOn

    implicitHeight: col.implicitHeight + Kirigami.Units.smallSpacing * 4
    opacity: ec.available ? 1 : 0.45

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.smallSpacing * 2
        spacing: Kirigami.Units.smallSpacing * 2

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing * 2

            Item {
                Layout.fillWidth: true
                implicitHeight: header.implicitHeight

                RowLayout {
                    id: header
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: Kirigami.Units.smallSpacing * 2

                    Rectangle {
                        implicitWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.smallSpacing * 2
                        implicitHeight: implicitWidth
                        radius: width / 2
                        color: ec.isOn ? (fanToggle.containsMouse ? Qt.lighter(Bright.AMBER, 1.08) : Bright.AMBER)
                            : Qt.alpha(Kirigami.Theme.textColor, fanToggle.containsMouse ? 0.2 : 0.12)
                        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            implicitWidth: Kirigami.Units.iconSizes.smallMedium
                            implicitHeight: Kirigami.Units.iconSizes.smallMedium
                            source: Qt.resolvedUrl("../../icons/ceiling-fan.svg")
                            isMask: true
                            color: ec.isOn ? Bright.ON_TEXT : Kirigami.Theme.textColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        PlasmaComponents3.Label {
                            objectName: "nameLabel"
                            Layout.fillWidth: true
                            text: fan.label || ec.name
                            elide: Text.ElideRight
                            font.bold: true
                        }

                        PlasmaComponents3.Label {
                            objectName: "stateLabel"
                            Layout.fillWidth: true
                            text: ec.isOn && speeds.shownSpeed > 0
                                ? (fan.strings.speed || "Speed") + " " + speeds.shownSpeed
                                : ec.stateText
                            elide: Text.ElideRight
                            opacity: 0.7
                        }
                    }
                }

                InputArea {
                    id: fanToggle
                    objectName: "fanToggle"
                    hoverHighlight: false
                    anchors.fill: parent
                    enabledInput: ec.available
                    onTapped: ec.activate()
                    onDetailsRequested: fan.detailsRequested(fan.entityId)
                }
            }

            Rectangle {
                objectName: "fanLightButton"
                visible: fan.lightId.length > 0
                implicitWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.smallSpacing * 2
                implicitHeight: implicitWidth
                radius: width / 2
                color: fan.lightOn ? Qt.rgba(1, 1, 1, 0.9) : Qt.alpha(Kirigami.Theme.textColor, 0.12)
                opacity: lc.available ? 1 : 0.45

                Kirigami.Icon {
                    anchors.centerIn: parent
                    implicitWidth: Kirigami.Units.iconSizes.smallMedium
                    implicitHeight: Kirigami.Units.iconSizes.smallMedium
                    source: Qt.resolvedUrl("../../icons/fan-light.svg")
                    isMask: true
                    color: fan.lightOn ? Bright.ON_TEXT : Kirigami.Theme.textColor
                }

                InputArea {
                    anchors.fill: parent
                    enabledInput: lc.available
                    onTapped: lc.activate()
                    onDetailsRequested: fan.detailsRequested(fan.lightId)
                }
            }
        }

        FanSpeedChips {
            id: speeds
            Layout.fillWidth: true
            haManager: fan.haManager
            entityId: fan.entityId
            onDetailsRequested: function (id) { fan.detailsRequested(id); }
        }
    }
}
