import QtQuick
import org.kde.kirigami as Kirigami
import "../theme"

// Pointer handling shared by the frosted controls. Left click taps; right click or
// a 500 ms hold asks for the detail page; wheel and drag are opt-in. A disabled
// wheel lets the event through so the surrounding Flickable still scrolls.
// Hovering lightens the control slightly, following its parent's corner radius.
MouseArea {
    id: area

    property bool enabledInput: true
    property bool wheelEnabled: false
    property bool dragEnabled: false
    property real pressX: 0
    property real pressY: 0
    property bool _dragging: false
    property bool _suppressClick: false
    property bool hoverHighlight: true

    signal tapped(real x, real y)
    signal detailsRequested()
    signal wheelMoved(int angleDeltaY, real x, real y)
    signal dragMoved(real x, real y, bool final)

    enabled: enabledInput
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    pressAndHoldInterval: 500
    preventStealing: dragEnabled
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        objectName: "hoverHighlight"
        anchors.fill: parent
        visible: area.hoverHighlight
        radius: area.parent && area.parent.radius !== undefined ? area.parent.radius : 0
        // Dark tint on white "on" tiles, light tint on glass.
        color: area.parent && area.parent.active ? "#000000" : Kirigami.Theme.textColor
        opacity: area.containsMouse ? (area.pressed ? 0.12 : 0.07) : 0
        Behavior on opacity { NumberAnimation { duration: Kirigami.Units.shortDuration } }
    }

    // Retro keys sink while held: tell the parent, if it is a key.
    onPressedChanged: if (parent && parent.keyDown !== undefined) parent.keyDown = pressed && !!(pressedButtons & Qt.LeftButton)

    onPressed: function (mouse) {
        pressX = mouse.x;
        pressY = mouse.y;
        _dragging = false;
        _suppressClick = false;
    }

    onPositionChanged: function (mouse) {
        if (!dragEnabled || !(pressedButtons & Qt.LeftButton)) return;
        if (!_dragging && Math.abs(mouse.x - pressX) + Math.abs(mouse.y - pressY) < 6) return;
        _dragging = true;
        dragMoved(mouse.x, mouse.y, false);
    }

    onReleased: function (mouse) {
        if (!_dragging) return;
        _dragging = false;
        _suppressClick = true;
        dragMoved(mouse.x, mouse.y, true);
    }

    onPressAndHold: function (mouse) {
        if (_dragging || mouse.button !== Qt.LeftButton) return;
        _suppressClick = true;
        detailsRequested();
    }

    onClicked: function (mouse) {
        if (_suppressClick) return;
        if (mouse.button === Qt.RightButton) detailsRequested();
        else tapped(mouse.x, mouse.y);
    }

    onWheel: function (wheel) {
        if (!wheelEnabled) {
            wheel.accepted = false;
            return;
        }
        wheelMoved(wheel.angleDelta.y, wheel.x, wheel.y);
    }
}
