import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// Home-app style tile for any favourite. Lights get a brightness bar along the
// bottom edge and respond to the scroll wheel.
GlassPanel {
    id: tile
    objectName: "glassTile"

    property var haManager: null
    property string entityId: ""
    property string label: ""
    property var strings: ({})
    // Narrow tiles (three to a row) stack the icon above the name so the name fits.
    property bool compact: false
    signal detailsRequested(string entityId)

    readonly property bool isLight: ec.group === "lights"
    readonly property color contentColor: active ? Skin.activeText : Kirigami.Theme.textColor

    implicitHeight: compact ? body.implicitHeight + Kirigami.Units.smallSpacing * 4 : Kirigami.Units.gridUnit * 3.4
    // Retro: a lit light turns the whole tile pink, like any other "on" key.
    active: isLight ? (Skin.retro && ctl.displayOn) : ec.isOn
    opacity: ec.available ? 1 : 0.45
    shadowOn: ec.available
    clip: !Skin.retro

    EntityControl { id: ec; haManager: tile.haManager; entityId: tile.entityId; strings: tile.strings }
    BrightnessController { id: ctl; haManager: tile.isLight ? tile.haManager : null; entityId: tile.entityId }

    Rectangle {
        visible: tile.isLight && ctl.displayOn
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: tile.radius / 2
        anchors.bottomMargin: 2 + Skin.borderWidth - 1
        height: Math.round(Kirigami.Units.smallSpacing * 0.75)
        width: (parent.width - tile.radius) * ctl.displayPct / 100
        radius: height / 2
        color: Skin.fill
        Behavior on width { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    GridLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: Kirigami.Units.smallSpacing * 2
        columns: tile.compact ? 1 : 2
        columnSpacing: Kirigami.Units.smallSpacing * 2
        rowSpacing: Kirigami.Units.smallSpacing

        Rectangle {
            implicitWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.smallSpacing * 2
            implicitHeight: implicitWidth
            radius: Skin.r(width / 2)
            color: Skin.retro ? Skin.win
                : tile.isLight && ctl.displayOn ? Bright.AMBER
                : (tile.active ? Qt.rgba(0, 0, 0, 0.08) : Qt.alpha(Kirigami.Theme.textColor, 0.12))
            border.width: Skin.wellBorderWidth
            border.color: Skin.border(Kirigami.Theme.textColor)

            Kirigami.Icon {
                anchors.centerIn: parent
                implicitWidth: Kirigami.Units.iconSizes.smallMedium
                implicitHeight: Kirigami.Units.iconSizes.smallMedium
                source: tile.isLight ? Bright.iconFor(tile.entityId, ec.name, ctl.displayOn) : ec.iconName
                isMask: true
                color: tile.isLight && ctl.displayOn ? Skin.activeText : tile.contentColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            PlasmaComponents3.Label {
                objectName: "nameLabel"
                Layout.fillWidth: true
                text: tile.label || ec.name
                elide: Text.ElideRight
                font.bold: true
                color: tile.contentColor
            }

            PlasmaComponents3.Label {
                objectName: "stateLabel"
                Layout.fillWidth: true
                text: tile.isLight && ec.available
                    ? (ctl.displayOn ? ctl.displayPct + "%" : (tile.strings.off || "Off"))
                    : ec.stateText
                elide: Text.ElideRight
                opacity: Skin.subOpacity
                color: tile.contentColor
            }
        }
    }

    InputArea {
        anchors.fill: parent
        enabledInput: ec.available
        wheelEnabled: tile.isLight && ctl.dimmable
        onTapped: if (!ec.activate()) tile.detailsRequested(tile.entityId)
        onDetailsRequested: tile.detailsRequested(tile.entityId)
        onWheelMoved: function (dy) { ctl.scroll(dy); }
    }
}
