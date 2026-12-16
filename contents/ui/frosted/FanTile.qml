import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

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
    group: true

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
                        radius: Skin.r(width / 2)
                        color: ec.isOn ? (fanToggle.containsMouse ? Qt.lighter(Skin.selectedFill, 1.08) : Skin.selectedFill)
                            : (fanToggle.containsMouse ? Skin.wellFillHover(Kirigami.Theme.textColor) : Skin.wellFill(Kirigami.Theme.textColor))
                        border.width: Skin.wellBorderWidth
                        border.color: Skin.border(Kirigami.Theme.textColor)
                        KeyShadow { show: ec.available; down: fanToggle.pressed }
                        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                        Kirigami.Icon {
                            anchors.centerIn: parent
                            implicitWidth: Kirigami.Units.iconSizes.smallMedium
                            implicitHeight: Kirigami.Units.iconSizes.smallMedium
                            source: Qt.resolvedUrl("../../icons/ceiling-fan.svg")
                            isMask: true
                            color: ec.isOn ? Skin.activeText : Kirigami.Theme.textColor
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
                            opacity: Skin.subOpacity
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
                property bool keyDown: false
                radius: Skin.r(width / 2)
                color: fan.lightOn ? Skin.activeFill : Skin.wellFill(Kirigami.Theme.textColor)
                border.width: Skin.wellBorderWidth
                border.color: Skin.border(Kirigami.Theme.textColor)
                opacity: lc.available ? 1 : 0.45
                KeyShadow { show: lc.available && ec.available; down: parent.keyDown }

                Kirigami.Icon {
                    anchors.centerIn: parent
                    implicitWidth: Kirigami.Units.iconSizes.smallMedium
                    implicitHeight: Kirigami.Units.iconSizes.smallMedium
                    source: Qt.resolvedUrl("../../icons/fan-light.svg")
                    isMask: true
                    color: fan.lightOn ? Skin.activeText : Kirigami.Theme.textColor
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
