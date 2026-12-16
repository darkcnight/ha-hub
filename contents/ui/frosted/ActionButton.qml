import QtQuick
import org.kde.kirigami as Kirigami
import "brightness.js" as Bright
import "../theme"

// A round button like RoundButton, for something that is not an entity (the door
// camera page). Same circle, icon size, caption and hover; white while `active`.
// Follows the appearance (theme/Skin.qml) the same way RoundButton does.
Item {
    id: btn
    objectName: "actionButton"

    property string iconName: ""
    property string label: ""
    property bool active: false
    property bool showCaption: true
    signal clicked()

    implicitWidth: Kirigami.Units.gridUnit * 4
    implicitHeight: circle.height + (showCaption ? Kirigami.Units.smallSpacing + caption.height : 0)

    GlassPanel {
        id: circle
        objectName: "circle"
        anchors.horizontalCenter: parent.horizontalCenter
        width: Kirigami.Units.gridUnit * 2.8
        height: width
        radius: Skin.r(width / 2)
        active: btn.active

        Kirigami.Icon {
            anchors.centerIn: parent
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: Kirigami.Units.iconSizes.smallMedium
            source: btn.iconName
            isMask: true
            color: btn.active ? Skin.activeText : Kirigami.Theme.textColor
        }

        InputArea {
            anchors.fill: parent
            onTapped: btn.clicked()
            onDetailsRequested: btn.clicked()
        }
    }

    Text {
        id: caption
        objectName: "nameLabel"
        visible: btn.showCaption
        anchors.top: circle.bottom
        anchors.topMargin: Kirigami.Units.smallSpacing
        width: parent.width
        height: Math.ceil(captionMetrics.height) * 2
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignTop
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        FontMetrics { id: captionMetrics; font: caption.font }
        text: btn.label
        color: Kirigami.Theme.textColor
        font.pointSize: Kirigami.Theme.smallFont.pointSize
        // A plain Text does not inherit the popup font the way the Labels do.
        FontRole { family: Skin.uiFamily }
    }
}
