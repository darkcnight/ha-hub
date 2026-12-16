import QtQuick

// Retro appearance: the "desktop" gradient with one window on it, whose title bar sits
// behind the popup header. Draws nothing in the Default appearance.
Item {
    id: backdrop

    // Height of the title bar, measured from the top of the window; 0 for no title bar.
    property real titleHeight: 0
    // False leaves out the desktop gradient, for a window that floats on the real desktop.
    property bool desk: true
    // Gap between the popup edge and the window.
    readonly property real inset: 4
    readonly property real frame: inset + Skin.borderWidth

    visible: Skin.retro

    Rectangle {
        visible: backdrop.desk
        anchors.fill: parent
        radius: 6
        gradient: Gradient {
            GradientStop { position: 0; color: Skin.desk1 }
            GradientStop { position: 1; color: Skin.desk2 }
        }
    }

    Rectangle {
        x: win.x + Skin.windowShadow
        y: win.y + Skin.windowShadow
        width: win.width
        height: win.height
        radius: win.radius
        color: Skin.pink
    }

    Rectangle {
        id: win
        objectName: "retroWindow"
        x: backdrop.inset
        y: backdrop.inset
        width: backdrop.width - backdrop.inset * 2 - Skin.windowShadow
        height: backdrop.height - backdrop.inset * 2 - Skin.windowShadow
        radius: 10
        color: Skin.line

        // Face, inside the outline.
        Rectangle {
            anchors.fill: parent
            anchors.margins: Skin.borderWidth
            radius: win.radius - Skin.borderWidth
            color: Skin.win

            Rectangle {
                id: bar
                objectName: "retroTitleBar"
                topLeftRadius: win.radius - Skin.borderWidth
                topRightRadius: win.radius - Skin.borderWidth
                visible: backdrop.titleHeight > 0
                width: parent.width
                height: backdrop.titleHeight
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Skin.bar1 }
                    GradientStop { position: 1; color: Skin.bar2 }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.bottom
                    height: Skin.borderWidth
                    color: Skin.line
                }
            }
        }
    }
}
