import QtQuick
import org.kde.kirigami as Kirigami
import "brightness.js" as Bright
import "../theme"

// Rounded translucent panel. The popup's KWin blur shows through the fill.
Rectangle {
    property bool active: false
    property real warmth: 0
    // A box that holds other controls (fan, aircon) rather than a key you press.
    property bool group: false
    // Set by the InputArea inside while it is pressed.
    property bool keyDown: false
    // False hides the retro shadow, e.g. while the panel is see-through.
    property bool shadowOn: true

    radius: Skin.r(Kirigami.Units.gridUnit)
    color: Skin.panelFill(Kirigami.Theme.textColor, active, warmth, group)
    border.width: Skin.borderWidth
    border.color: Skin.border(Kirigami.Theme.textColor)

    KeyShadow { show: !parent.group && parent.shadowOn; down: parent.keyDown }

    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
}
