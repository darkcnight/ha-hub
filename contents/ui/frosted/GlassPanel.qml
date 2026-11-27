import QtQuick
import org.kde.kirigami as Kirigami
import "brightness.js" as Bright

// Rounded translucent panel. The popup's KWin blur shows through the fill.
Rectangle {
    property bool active: false
    property real warmth: 0

    radius: Kirigami.Units.gridUnit
    color: active
        ? Qt.rgba(1, 1, 1, 0.9)
        : Qt.tint(Qt.alpha(Kirigami.Theme.textColor, Bright.GLASS_FILL_ALPHA), Qt.alpha(Bright.AMBER, warmth))
    border.width: 1
    border.color: Qt.alpha(Kirigami.Theme.textColor, Bright.GLASS_BORDER_ALPHA)

    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
}
