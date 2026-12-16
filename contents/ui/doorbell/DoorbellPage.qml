import QtQuick
import QtQuick.Window
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "doorbell.js" as Door
import "../theme"

// The door camera page inside the widget, with the same header bar as a detail page.
// The picture only runs while this page is on screen in a visible window.
// Follows the appearance (theme/Skin.qml) like the detail pages: in Retro desktop the
// header is a title bar and the pictures are outlined.
PlasmaComponents3.Page {
    id: page

    property var controller: null
    property bool frosted: true
    // False while the widget's own pop-up is closed.
    property bool widgetOpen: true
    // Pinned: the widget stays open when you click outside it (main.qml acts on this).
    property bool pinned: false

    signal backRequested()
    signal pinToggled()
    signal popOutRequested()

    function tr(text) {
        return typeof i18n === "function" ? i18n(text) : text;
    }

    readonly property string cameraName: {
        var c = controller ? controller.cameraObj : null;
        return c && c.attributes && c.attributes.friendly_name ? c.attributes.friendly_name : tr("Door camera");
    }

    header: PlasmaComponents3.ToolBar {
        id: pageHeader
        implicitHeight: headerRow.implicitHeight + Kirigami.Units.smallSpacing * (page.frosted ? 3 : 1.5)
        background: Rectangle {
            objectName: "glassHeader"
            visible: page.frosted
            color: Skin.sectionFill(Kirigami.Theme.textColor)
            border.width: Skin.borderWidth
            border.color: Skin.border(Kirigami.Theme.textColor)
            radius: Skin.r(Kirigami.Units.gridUnit)
            // Retro: the bar is a window title bar.
            gradient: Skin.retro ? titleGradient : null
            Gradient {
                id: titleGradient
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Skin.bar1 }
                GradientStop { position: 1; color: Skin.bar2 }
            }
        }

        // Retro: white text on the title bar. Applied from a Loader so that Default never
        // touches the header's Kirigami theme at all.
        Loader {
            active: Skin.retro && page.frosted
            visible: false
            sourceComponent: Item {
                Component.onCompleted: {
                    pageHeader.Kirigami.Theme.inherit = false;
                    pageHeader.Kirigami.Theme.textColor = Skin.barText;
                    pageHeader.Kirigami.Theme.disabledTextColor = Qt.alpha(Skin.barText, 0.85);
                }
                Component.onDestruction: {
                    pageHeader.Kirigami.Theme.textColor = undefined;
                    pageHeader.Kirigami.Theme.disabledTextColor = undefined;
                    pageHeader.Kirigami.Theme.inherit = true;
                }
            }
        }

        RowLayout {
            id: headerRow
            anchors.fill: parent
            anchors.leftMargin: Kirigami.Units.smallSpacing
            anchors.rightMargin: Kirigami.Units.smallSpacing
            anchors.bottomMargin: page.frosted ? Kirigami.Units.smallSpacing * 1.5 : 0
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.ToolButton {
                objectName: "backButton"
                icon.name: "go-previous"
                text: page.tr("Back")
                onClicked: page.backRequested()
            }

            ColumnLayout {
                spacing: 0
                Layout.fillWidth: true

                PlasmaComponents3.Label {
                    text: page.cameraName
                    font.bold: true
                    font.pointSize: Qt.application.font.pointSize * 1.05
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                PlasmaComponents3.Label {
                    objectName: "presenceLabel"
                    text: !page.controller ? ""
                        : page.controller.privacy ? page.tr("Privacy mode is on")
                        : page.controller.visitorOn ? page.tr("Doorbell pressed")
                        : page.controller.personOn ? page.tr("Someone is at the door")
                        : page.tr("Nobody at the door")
                    font.pointSize: Kirigami.Theme.smallFont.pointSize * 0.82
                    color: Kirigami.Theme.disabledTextColor
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            PlasmaComponents3.ToolButton {
                objectName: "popOutButton"
                icon.name: "window-new"
                onClicked: page.popOutRequested()
                PlasmaComponents3.ToolTip.text: page.tr("Pop out into its own window (movable, any monitor)")
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
            PlasmaComponents3.ToolButton {
                objectName: "pinButton"
                checkable: true
                checked: page.pinned
                icon.name: page.pinned ? "window-pin" : "window-unpin"
                onClicked: page.pinToggled()
                PlasmaComponents3.ToolTip.text: page.pinned ? page.tr("Unpin: close when clicking outside") : page.tr("Pin: keep open when clicking outside")
                PlasmaComponents3.ToolTip.visible: hovered
                PlasmaComponents3.ToolTip.delay: Kirigami.Units.toolTipDelay
            }
            PlasmaComponents3.ToolButton {
                objectName: "pageMuteButton"
                visible: view.streamHasAudio || (page.controller && page.controller.sound)
                icon.name: page.controller && page.controller.sound ? "audio-volume-high-symbolic" : "audio-volume-muted-symbolic"
                onClicked: page.controller.soundToggleRequested(!page.controller.sound)
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Kirigami.Units.smallSpacing * 1.5
        spacing: Kirigami.Units.smallSpacing * 1.5

        DoorbellView {
            id: view
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(Math.round(width / aspect), page.height * 0.7)
            controller: page.controller
            active: page.visible && page.widgetOpen && Window.window !== null && Window.window.visible
        }

        // Last person picture, when an image entity is set. Hidden in privacy mode.
        RowLayout {
            objectName: "lastPerson"
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing * 1.5
            visible: lastImage.source.toString().length > 0 && lastImage.status === Image.Ready

            Rectangle {
                implicitWidth: Kirigami.Units.gridUnit * 5
                implicitHeight: Kirigami.Units.gridUnit * 5
                radius: Skin.retro ? 3 : Kirigami.Units.smallSpacing * 2
                color: "black"
                clip: true

                Rectangle {
                    visible: Skin.retro
                    anchors.fill: parent
                    z: 10
                    radius: parent.radius
                    color: "transparent"
                    border.width: Skin.borderWidth
                    border.color: Skin.line
                }

                Image {
                    id: lastImage
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                    // A new picture changes the entity's state, which is the cache key here.
                    source: view.active && page.controller && !page.controller.privacy && page.controller.imageObj
                        ? Door.pictureUrl(page.controller.baseUrl, page.controller.imageObj, page.controller.imageObj.state)
                        : ""
                }
            }
            PlasmaComponents3.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                color: Kirigami.Theme.disabledTextColor
                text: {
                    var o = page.controller ? page.controller.imageObj : null;
                    var when = o ? new Date(o.state) : null;
                    var stamp = when && !isNaN(when.getTime()) ? Qt.formatDateTime(when, Qt.locale().dateTimeFormat(Locale.ShortFormat)) : "";
                    return page.tr("Last person seen") + (stamp ? "\n" + stamp : "");
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
