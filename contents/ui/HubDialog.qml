import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "theme"

// The widget's main window: Plasma's own dialog (so it opens next to the panel icon, on
// the icon's monitor, and closes on a click outside) with its frame switched off. What
// shows is just our content: the retro window, or a plain rounded window by default.
PlasmaCore.Dialog {
    id: dlg

    property Component content: null
    property bool shown: false
    property bool keepOpen: false

    signal closeRequested()

    visible: shown
    backgroundHints: PlasmaCore.Dialog.NoBackground
    hideOnWindowDeactivate: !keepOpen
    onVisibleChanged: if (!visible && shown) closeRequested()

    mainItem: Item {
        implicitWidth: loader.item ? loader.item.implicitWidth : 400
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
        Layout.minimumHeight: implicitHeight
        implicitHeight: Math.min(loader.item ? loader.item.implicitHeight : 500, Screen.desktopAvailableHeight * 0.92)

        // Default appearance: a plain window. Retro draws its own (theme/Backdrop).
        Rectangle {
            anchors.fill: parent
            visible: !Skin.retro
            radius: Kirigami.Units.gridUnit * 0.75
            color: Kirigami.Theme.backgroundColor
            border.width: 1
            border.color: Qt.alpha(Kirigami.Theme.textColor, 0.2)
        }
        Loader {
            id: loader
            anchors.fill: parent
            sourceComponent: dlg.content
        }
    }
}
