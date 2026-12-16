import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// Control Centre style vertical light pill. The amber fill height is the
// brightness; tap toggles, drag or scroll sets the brightness.
Item {
    id: pill
    objectName: "lightPill"

    property var haManager: null
    property string entityId: ""
    property string label: ""
    property var strings: ({})
    property bool showLabel: true
    property color fillColor: Skin.fill
    property alias controller: ctl
    signal detailsRequested(string entityId)

    // Retro pills are a little narrower: the window frame takes some of the popup's width.
    implicitWidth: Kirigami.Units.gridUnit * (Skin.retro ? 4.2 : 4.7)
    implicitHeight: Kirigami.Units.gridUnit * 8.5 + (showLabel ? caption.height + Kirigami.Units.smallSpacing : 0)
    opacity: ctl.available ? 1 : 0.45

    BrightnessController { id: ctl; haManager: pill.haManager; entityId: pill.entityId }

    GlassPanel {
        id: body
        objectName: "body"
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: caption.visible ? caption.top : parent.bottom
        anchors.bottomMargin: caption.visible ? Kirigami.Units.smallSpacing : 0
        radius: Skin.r(Kirigami.Units.gridUnit * 1.2)
        active: !ctl.dimmable && ctl.isOn
        shadowOn: ctl.available

        // The fill is a clipped window over a full-size rounded rectangle, so the
        // bottom corners stay round while the top edge stays flat.
        Item {
            id: fillClip
            objectName: "fill"
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: ctl.dimmable ? parent.height * ctl.displayPct / 100 : 0
            clip: true
            Behavior on height { NumberAnimation { duration: Kirigami.Units.shortDuration } }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: body.height
                radius: body.radius
                color: pill.fillColor
            }
        }

        PlasmaComponents3.Label {
            objectName: "pctLabel"
            anchors.top: parent.top
            anchors.topMargin: Kirigami.Units.smallSpacing * 2
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - Kirigami.Units.smallSpacing * 2
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            font.bold: true
            text: !ctl.available ? (pill.strings.unavailable || "Unavailable")
                : ctl.dimmable ? (ctl.displayOn ? ctl.displayPct + "%" : (pill.strings.off || "Off"))
                : (ctl.isOn ? (pill.strings.on || "On") : (pill.strings.off || "Off"))
            color: body.active || fillClip.height > body.height - (y + height / 2)
                ? Skin.activeText : Kirigami.Theme.textColor
        }

        Kirigami.Icon {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Kirigami.Units.smallSpacing * 2
            anchors.horizontalCenter: parent.horizontalCenter
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: Kirigami.Units.iconSizes.smallMedium
            source: Bright.iconFor(pill.entityId, pill.label, ctl.displayOn)
            isMask: true
            color: body.active || fillClip.height > body.height - (y + height / 2)
                ? Skin.activeText : Kirigami.Theme.textColor
        }

        InputArea {
            anchors.fill: parent
            enabledInput: ctl.available
            wheelEnabled: ctl.dimmable
            dragEnabled: ctl.dimmable
            onTapped: ctl.toggle()
            onDetailsRequested: pill.detailsRequested(pill.entityId)
            onWheelMoved: function (dy) { ctl.scroll(dy); }
            onDragMoved: function (x, y, final) { ctl.setFromFraction(1 - y / height, final); }
        }

        // Retro: the outline is redrawn over the fill, with a line along the fill's top edge.
        Rectangle {
            visible: Skin.retro && fillClip.height > 0 && fillClip.height < body.height
            y: body.height - fillClip.height
            width: parent.width
            height: Skin.borderWidth
            color: Skin.line
        }
        Rectangle {
            visible: Skin.retro
            anchors.fill: parent
            radius: body.radius
            color: "transparent"
            border.width: Skin.borderWidth
            border.color: Skin.line
        }
    }

    PlasmaComponents3.Label {
        id: caption
        objectName: "nameLabel"
        visible: pill.showLabel
        anchors.bottom: parent.bottom
        width: parent.width
        // Two lines reserved so long names wrap instead of eliding and pills stay level.
        height: Math.ceil(captionMetrics.height) * 2
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignTop
        wrapMode: Text.Wrap
        maximumLineCount: 2
        elide: Text.ElideRight
        font.pointSize: Kirigami.Theme.smallFont.pointSize
        FontMetrics { id: captionMetrics; font: caption.font }
        text: pill.label || (ctl.entity && ctl.entity.attributes && ctl.entity.attributes.friendly_name
            ? ctl.entity.attributes.friendly_name : pill.entityId)
    }
}
