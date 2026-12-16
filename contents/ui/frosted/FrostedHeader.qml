import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components 3.0 as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "../theme"

// Transparent popup header for the frosted styles. Strings come in through properties.
Item {
    id: header

    property string greeting: ""
    property string subtitle: ""
    property bool connected: false

    signal configureRequested()

    // Retro: the header is the window's title bar, so it sits inside the window frame.
    implicitHeight: row.implicitHeight + Kirigami.Units.smallSpacing * 2 + Skin.frameInset

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.topMargin: Skin.frameInset
        anchors.leftMargin: Kirigami.Units.smallSpacing * 1.5 + Skin.frameInset * 1.5
        anchors.rightMargin: Kirigami.Units.smallSpacing * 1.5 + Skin.frameInsetFar
        spacing: Kirigami.Units.smallSpacing

        ColumnLayout {
            spacing: 1
            Layout.fillWidth: true

            PlasmaComponents3.Label {
                objectName: "greetingLabel"
                text: header.greeting
                color: Skin.retro ? Skin.barText : Kirigami.Theme.textColor
                font.bold: !Skin.retro
                font.pointSize: Qt.application.font.pointSize * (Skin.retro ? 1.1 : 1.25)
                style: Skin.retro ? Text.Raised : Text.Normal
                styleColor: Skin.line
                FontRole {}
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            RowLayout {
                spacing: Kirigami.Units.smallSpacing
                Layout.fillWidth: true

                Kirigami.Icon {
                    objectName: "offlineIcon"
                    visible: !header.connected
                    source: "network-offline"
                    implicitWidth: Kirigami.Units.iconSizes.small
                    implicitHeight: Kirigami.Units.iconSizes.small
                }

                PlasmaComponents3.Label {
                    objectName: "subtitleLabel"
                    text: header.subtitle
                    color: Skin.retro ? Skin.barText : Kirigami.Theme.textColor
                    opacity: Skin.retro ? 0.95 : 0.6
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        PlasmaComponents3.ToolButton {
            objectName: "configureButton"
            flat: true
            icon.name: "configure"
            onClicked: header.configureRequested()

            // Retro: drawn as a window button.
            Loader {
                active: Skin.retro
                z: -1
                anchors.centerIn: parent
                width: Math.min(parent.width, parent.height) - 2
                height: width
                sourceComponent: Rectangle {
                    radius: 4
                    color: Skin.win
                    border.width: Skin.borderWidth
                    border.color: Skin.line
                }
            }
        }
    }
}
