import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.layershell as LayerShell
import "doorbell.js" as Door
import "../theme"

// The pop-up: a layer-shell surface pinned to a screen corner. It takes no keyboard
// focus, is not a task-bar window, and sits below fullscreen windows.
// Follows the appearance (theme/Skin.qml): in Retro desktop it is drawn as one of the
// retro windows (outline, offset shadow, gradient title bar, cream body).
Window {
    id: popup

    property var controller: null
    property int corner: 1
    property int popupWidth: 420
    // True: the screen you are working on. False: the primary screen.
    property bool activeScreen: true
    // A chosen monitor (QScreen.name); empty, or one that is unplugged, falls back to the
    // primary screen (or the screen in use, when activeScreen is set).
    property string screenName: ""
    readonly property var chosenScreen: {
        var list = Qt.application.screens;
        for (var i = 0; i < list.length; i++) if (screenName.length > 0 && list[i].name === screenName) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    screen: chosenScreen
    property bool shown: false

    readonly property var edges: Door.cornerEdges(corner)
    readonly property int pad: Kirigami.Units.smallSpacing * 2

    function tr(text) {
        return typeof i18n === "function" ? i18n(text) : text;
    }

    // No transient parent: the pop-up must show even when the widget's own window is hidden.
    transientParent: null
    visible: shown
    color: "transparent"
    flags: Qt.FramelessWindowHint | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
    width: Math.max(240, popupWidth)
    height: Math.round(frame.implicitHeight)
    title: "HA-Hub doorbell"

    LayerShell.Window.scope: "ha-hub-doorbell"
    LayerShell.Window.layer: LayerShell.Window.LayerTop
    LayerShell.Window.keyboardInteractivity: LayerShell.Window.KeyboardInteractivityNone
    LayerShell.Window.activateOnShow: false
    LayerShell.Window.exclusionZone: 0
    LayerShell.Window.screenConfiguration: activeScreen && screenName.length === 0 ? LayerShell.Window.ScreenFromCompositor : LayerShell.Window.ScreenFromQWindow
    LayerShell.Window.anchors: (edges.top ? LayerShell.Window.AnchorTop : LayerShell.Window.AnchorBottom)
        | (edges.left ? LayerShell.Window.AnchorLeft : LayerShell.Window.AnchorRight)
    LayerShell.Window.margins.top: Kirigami.Units.gridUnit
    LayerShell.Window.margins.bottom: Kirigami.Units.gridUnit
    LayerShell.Window.margins.left: Kirigami.Units.gridUnit
    LayerShell.Window.margins.right: Kirigami.Units.gridUnit

    Rectangle {
        id: frame
        anchors.fill: parent
        implicitHeight: column.implicitHeight + column.anchors.topMargin + column.anchors.bottomMargin
        radius: Kirigami.Units.gridUnit * 0.75
        color: Skin.retro ? "transparent" : Qt.alpha(Kirigami.Theme.backgroundColor, 0.94)
        border.width: Skin.retro ? 0 : 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.18)

        // Retro: the window, its shadow and the title bar behind the first row.
        Backdrop {
            id: retroWindow
            anchors.fill: parent
            desk: false
            titleHeight: column.anchors.topMargin + titleRow.height + Kirigami.Units.smallSpacing - retroWindow.frame
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: popup.pad
            // Retro: inside the window outline; the far sides also clear the shadow.
            anchors.topMargin: Skin.retro ? retroWindow.frame + Kirigami.Units.smallSpacing : popup.pad
            anchors.leftMargin: popup.pad + Skin.frameInset
            anchors.rightMargin: popup.pad + Skin.frameInsetFar
            anchors.bottomMargin: popup.pad + Skin.frameInsetFar
            spacing: popup.pad + (Skin.retro ? Kirigami.Units.smallSpacing : 0)

            RowLayout {
                id: titleRow
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                Kirigami.Icon {
                    source: "notifications-symbolic"
                    implicitWidth: Kirigami.Units.iconSizes.smallMedium
                    implicitHeight: Kirigami.Units.iconSizes.smallMedium
                    color: Skin.retro ? Skin.barText : Kirigami.Theme.textColor
                }
                Text {
                    objectName: "popupTitle"
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: Skin.retro ? Skin.barText : Kirigami.Theme.textColor
                    font.bold: !Skin.retro
                    font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.1
                    style: Skin.retro ? Text.Raised : Text.Normal
                    styleColor: Skin.line
                    FontRole {}
                    text: popup.controller && popup.controller.rang
                        ? popup.tr("Someone rang the doorbell")
                        : popup.tr("Someone is at the door")
                }
                PopupButton {
                    objectName: "muteButton"
                    iconName: popup.controller && popup.controller.sound ? "audio-volume-high-symbolic" : "audio-volume-muted-symbolic"
                    onClicked: popup.controller.soundToggleRequested(!popup.controller.sound)
                }
                PopupButton {
                    objectName: "closeButton"
                    iconName: "window-close-symbolic"
                    onClicked: popup.controller.dismiss()
                }
            }

            DoorbellView {
                id: view
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(width / aspect)
                controller: popup.controller
                active: popup.shown && popup.visible
            }
        }
    }

    component PopupButton: Rectangle {
        id: button
        property string iconName: ""
        signal clicked()

        implicitWidth: Kirigami.Units.iconSizes.smallMedium + Kirigami.Units.smallSpacing * 2
        implicitHeight: implicitWidth
        // Retro: a window button, like the settings button in the widget's title bar.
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
