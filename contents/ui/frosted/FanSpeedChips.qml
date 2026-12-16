import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// One round button per fixed fan speed (from percentage_step). Tapping sets that speed;
// the tapped speed shows at once and falls back to HA's value after 3 s if HA disagrees.
RowLayout {
    id: chips
    objectName: "fanSpeedChips"

    property var haManager: null
    property string entityId: ""
    signal detailsRequested(string entityId)

    EntityControl { id: ec; haManager: chips.haManager; entityId: chips.entityId }

    readonly property var attrs: ec.entity && ec.entity.attributes ? ec.entity.attributes : ({})
    readonly property int count: Bright.fanSpeedCount(attrs)
    readonly property int haSpeed: ec.isOn ? Bright.fanSpeedOf(attrs.percentage, count) : 0
    property int pendingSpeed: -1
    readonly property int shownSpeed: pendingSpeed >= 0 ? pendingSpeed : haSpeed

    onHaSpeedChanged: if (haSpeed === pendingSpeed) pendingSpeed = -1

    function setSpeed(n) {
        if (!ec.available || !haManager) return;
        pendingSpeed = n;
        pendingTimer.restart();
        haManager.callService("fan", "set_percentage", entityId, { percentage: Bright.fanPercentFor(n, count) });
    }

    Timer { id: pendingTimer; interval: 3000; onTriggered: chips.pendingSpeed = -1 }

    visible: count > 0
    spacing: Kirigami.Units.smallSpacing

    Repeater {
        model: chips.count

        delegate: Rectangle {
            id: chip
            objectName: "speedChip"
            required property int index
            readonly property int speed: index + 1
            readonly property bool current: chips.shownSpeed === speed

            Layout.fillWidth: true
            Layout.maximumWidth: Kirigami.Units.gridUnit * 3
            implicitHeight: Kirigami.Units.gridUnit * 1.8
            property bool keyDown: false
            radius: Skin.r(height / 2)
            color: current ? Skin.selectedFill : Skin.wellFill(Kirigami.Theme.textColor)
            border.width: Skin.wellBorderWidth
            border.color: Skin.border(Kirigami.Theme.textColor)
            KeyShadow { show: ec.available; down: chip.keyDown }
            SelectedBar { selected: chip.current }
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

            PlasmaComponents3.Label {
                anchors.centerIn: parent
                text: chip.speed
                font.bold: chip.current && !Skin.retro
                FontRole {}
                color: chip.current ? Skin.activeText : Kirigami.Theme.textColor
            }

            InputArea {
                anchors.fill: parent
                enabledInput: ec.available
                onTapped: chips.setSpeed(chip.speed)
                onDetailsRequested: chips.detailsRequested(chips.entityId)
            }
        }
    }
}
