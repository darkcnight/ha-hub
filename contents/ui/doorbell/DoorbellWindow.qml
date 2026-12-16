import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "../theme"

// The camera popped out of the widget: an ordinary frameless window. Drag the title bar
// to move it (also to another monitor), drag the corner to resize, close with the X.
// It stays until closed; clicking elsewhere does nothing.
Window {
    id: win

    property var controller: null
    property bool shown: false
    property var targetScreen: null
    property int startWidth: 420

    signal closeRequested()

    function tr(text) {
        return typeof i18n === "function" ? i18n(text) : text;
    }

    transientParent: null
    visible: shown
    color: "transparent"
    flags: Qt.Tool | Qt.FramelessWindowHint
    title: "HA-Hub camera"
    minimumWidth: 240
    minimumHeight: 160
    width: Math.max(240, startWidth)
    height: Math.round(frame.implicitHeight)
    screen: targetScreen ? targetScreen : (Qt.application.screens.length ? Qt.application.screens[0] : null)

    Rectangle {
        id: frame
        anchors.fill: parent
        implicitHeight: column.implicitHeight + column.anchors.topMargin + column.anchors.bottomMargin
        radius: Kirigami.Units.gridUnit * 0.75
        color: Skin.retro ? "transparent" : Qt.alpha(Kirigami.Theme.backgroundColor, 0.96)
        border.width: Skin.retro ? 0 : 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.18)

        Backdrop {
            id: retroWindow
            anchors.fill: parent
            desk: false
            titleHeight: column.anchors.topMargin + titleRow.height + Kirigami.Units.smallSpacing - retroWindow.frame
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            readonly property real pad: Kirigami.Units.smallSpacing * 2
            anchors.margins: pad
            anchors.topMargin: Skin.retro ? retroWindow.frame + Kirigami.Units.smallSpacing : pad
            anchors.leftMargin: pad + Skin.frameInset
            anchors.rightMargin: pad + Skin.frameInsetFar
            anchors.bottomMargin: pad + Skin.frameInsetFar
            spacing: pad

            RowLayout {
                id: titleRow
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                // Dragging the title moves the window (compositor-driven, works across monitors).
                Text {
                    objectName: "windowTitle"
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: Skin.retro ? Skin.barText : Kirigami.Theme.textColor
                    font.bold: !Skin.retro
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                    style: Skin.retro ? Text.Raised : Text.Normal
                    styleColor: Skin.line
                    FontRole {}
                    text: {
                        var c = win.controller ? win.controller.cameraObj : null;
                        return c && c.attributes && c.attributes.friendly_name ? c.attributes.friendly_name : win.tr("Door camera");
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        onPressed: win.startSystemMove()
                    }
                }
                Btn {
                    iconName: win.controller && win.controller.sound ? "audio-volume-high-symbolic" : "audio-volume-muted-symbolic"
                    onClicked: win.controller.soundToggleRequested(!win.controller.sound)
                }
                Btn {
                    objectName: "closeButton"
                    iconName: "window-close-symbolic"
                    onClicked: win.closeRequested()
                }
            }

            DoorbellView {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(width / aspect)
                // Takes whatever height the window has (letterboxed), so it never spills out.
                Layout.fillHeight: true
                Layout.minimumHeight: Kirigami.Units.gridUnit * 4
                showBadge: false
                controller: win.controller
                active: win.shown && win.visible
            }
        }

        // Resize grip, bottom right.
        MouseArea {
            width: Kirigami.Units.gridUnit * 1.5
            height: width
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            cursorShape: Qt.SizeFDiagCursor
            onPressed: win.startSystemResize(Qt.RightEdge | Qt.BottomEdge)
        }
    }

    component Btn: Rectangle {
        id: button
        property string iconName: ""
        signal clicked()
        implicitWidth: Kirigami.Units.iconSizes.smallMedium + Kirigami.Units.smallSpacing * 2
        implicitHeight: implicitWidth
        radius: Skin.retro ? 4 : width / 2
        color: Skin.retro ? (area.pressed ? Skin.pinkSoft : area.containsMouse ? Qt.darker(Skin.win, 1.05) : Skin.win)
            : Qt.alpha(Kirigami.Theme.textColor, area.pressed ? 0.22 : area.containsMouse ? 0.14 : 0.07)
        border.width: Skin.retro ? Skin.borderWidth : 0
        border.color: Skin.line
        Kirigami.Icon {
            anchors.centerIn: parent
            width: Kirigami.Units.iconSizes.smallMedium
            height: width
            source: button.iconName
            color: Skin.retro ? Skin.line : Kirigami.Theme.textColor
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}
