import QtQuick
import QtQuick.Layouts
import org.kde.plasma.components 3.0 as PlasmaComponents3
import org.kde.kirigami as Kirigami

// Transparent popup header for the frosted styles. Strings come in through properties.
Item {
    id: header

    property string greeting: ""
    property string subtitle: ""
    property bool connected: false

    signal configureRequested()

    implicitHeight: row.implicitHeight + Kirigami.Units.smallSpacing * 2

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: Kirigami.Units.smallSpacing * 1.5
        anchors.rightMargin: Kirigami.Units.smallSpacing * 1.5
        spacing: Kirigami.Units.smallSpacing

        ColumnLayout {
            spacing: 1
            Layout.fillWidth: true

            PlasmaComponents3.Label {
                objectName: "greetingLabel"
                text: header.greeting
                color: Kirigami.Theme.textColor
                font.bold: true
                font.pointSize: Qt.application.font.pointSize * 1.25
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
                    color: Kirigami.Theme.textColor
                    opacity: 0.6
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
        }
    }
}
