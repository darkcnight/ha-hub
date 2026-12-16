import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// Pill-shaped chip: Ring header toggles and the action buttons under the ring.
GlassPanel {
    id: chip
    objectName: "glassChip"

    property var haManager: null
    property string entityId: ""
    property string label: ""
    property var strings: ({})
    signal detailsRequested(string entityId)

    readonly property color contentColor: active ? Skin.activeText : Kirigami.Theme.textColor

    active: ec.isOn
    opacity: ec.available ? 1 : 0.45
    radius: Skin.r(height / 2)
    shadowOn: ec.available
    implicitHeight: Kirigami.Units.gridUnit * 1.9
    implicitWidth: row.implicitWidth + Kirigami.Units.largeSpacing * 2

    EntityControl { id: ec; haManager: chip.haManager; entityId: chip.entityId; strings: chip.strings }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            implicitWidth: Kirigami.Units.iconSizes.small
            implicitHeight: Kirigami.Units.iconSizes.small
            source: ec.iconName
            isMask: true
            color: chip.contentColor
        }

        PlasmaComponents3.Label {
            objectName: "nameLabel"
            text: ec.available ? (chip.label || ec.name) : (chip.strings.unavailable || "Unavailable")
            color: chip.contentColor
            elide: Text.ElideRight
            Layout.maximumWidth: Kirigami.Units.gridUnit * 9
        }
    }

    InputArea {
        anchors.fill: parent
        enabledInput: ec.available
        onTapped: if (!ec.activate()) chip.detailsRequested(chip.entityId)
        onDetailsRequested: chip.detailsRequested(chip.entityId)
    }
}
