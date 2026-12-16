import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// Control Centre round button with a caption underneath. White when on.
Item {
    id: btn
    objectName: "roundButton"

    property var haManager: null
    property string entityId: ""
    property string label: ""
    property var strings: ({})
    property bool showCaption: true
    signal detailsRequested(string entityId)

    implicitWidth: Kirigami.Units.gridUnit * 4
    implicitHeight: circle.height + (showCaption ? Kirigami.Units.smallSpacing + caption.height : 0)
    opacity: ec.available ? 1 : 0.45

    EntityControl { id: ec; haManager: btn.haManager; entityId: btn.entityId; strings: btn.strings }

    GlassPanel {
        id: circle
        objectName: "circle"
        anchors.horizontalCenter: parent.horizontalCenter
        width: Kirigami.Units.gridUnit * 2.8
        height: width
        radius: Skin.r(width / 2)
        active: ec.isOn
        shadowOn: ec.available

        Kirigami.Icon {
            anchors.centerIn: parent
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: Kirigami.Units.iconSizes.smallMedium
            source: ec.iconName
            isMask: true
            color: ec.isOn ? Skin.activeText : Kirigami.Theme.textColor
        }

        InputArea {
            anchors.fill: parent
            enabledInput: ec.available
            onTapped: if (!ec.activate()) btn.detailsRequested(btn.entityId)
            onDetailsRequested: btn.detailsRequested(btn.entityId)
        }
    }

    PlasmaComponents3.Label {
        id: caption
        objectName: "nameLabel"
        visible: btn.showCaption
        anchors.top: circle.bottom
        anchors.topMargin: Kirigami.Units.smallSpacing
        width: parent.width
        // Two lines reserved so long names wrap and buttons in a row stay level.
        height: Math.ceil(captionMetrics.height) * 2
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignTop
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        FontMetrics { id: captionMetrics; font: caption.font }
        text: ec.available ? (btn.label || ec.name) : (btn.strings.unavailable || "Unavailable")
        font.pointSize: Kirigami.Theme.smallFont.pointSize
    }
}
