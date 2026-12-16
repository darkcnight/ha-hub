pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import "../../services" as Services

// Doorbell camera settings. Everything is off or empty until filled in here.
Kirigami.ScrollablePage {
    id: page
    title: i18n("Doorbell")
    topPadding: Kirigami.Units.smallSpacing

    property bool cfg_doorbellShowButton: false
    property string cfg_doorbellCameraEntity: ""
    property string cfg_doorbellPersonEntity: ""
    property string cfg_doorbellVisitorEntity: ""
    property string cfg_doorbellPrivacyEntity: ""
    property string cfg_doorbellImageEntity: ""
    property int cfg_doorbellStreamMode: 1
    property string cfg_doorbellStreamUrl: ""
    property int cfg_doorbellHaMethod: 0
    property bool cfg_doorbellPopupEnabled: false
    property int cfg_doorbellCorner: 1
    property int cfg_doorbellScreen: 0
    property string cfg_doorbellScreenName: ""
    property int cfg_doorbellPopupWidth: 420
    property int cfg_doorbellCloseDelay: 10
    property bool cfg_doorbellSound: false

    property string cfg_host: ""
    property string cfg_port: "8123"
    property bool cfg_useSsl: false
    property string cfg_accessToken: ""

    Services.HAManager {
        id: haManager
        host: page.cfg_host
        port: parseInt(page.cfg_port) || 8123
        useSsl: page.cfg_useSsl
        accessToken: page.cfg_accessToken
    }

    Component.onCompleted: {
        if (!page.cfg_host || page.cfg_host.length === 0 || !page.cfg_accessToken || page.cfg_accessToken.length === 0) {
            haManager.loadSharedCredentials();
        } else {
            haManager.startAutoConnect();
        }
        _rebuildIds();
    }

    // Sorted entity ids for the pickers. Only reassigned when the set of entities
    // changes, so busy sensors don't reset an open drop-down.
    property var entityIds: []
    function _rebuildIds() {
        var keys = Object.keys(haManager.entities || {});
        if (keys.length === entityIds.length) return;
        keys.sort();
        entityIds = keys;
    }
    function idsFor(domains) {
        var out = [];
        for (var i = 0; i < entityIds.length; i++) {
            if (domains.indexOf(entityIds[i].split(".")[0]) >= 0) out.push(entityIds[i]);
        }
        return out;
    }

    // Monitors, for the pop-up picker and its preview. Qt lists the primary one first.
    readonly property var screens: Qt.application.screens
    function screenLabel(sc) {
        return sc.name + " (" + sc.width + "×" + sc.height + (sc.model ? ", " + sc.model : "") + ")";
    }
    function virtualBounds() {
        var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
        for (var i = 0; i < screens.length; i++) {
            var sc = screens[i];
            x0 = Math.min(x0, sc.virtualX); y0 = Math.min(y0, sc.virtualY);
            x1 = Math.max(x1, sc.virtualX + sc.width); y1 = Math.max(y1, sc.virtualY + sc.height);
        }
        return screens.length ? { x: x0, y: y0, w: x1 - x0, h: y1 - y0 } : { x: 0, y: 0, w: 1920, h: 1080 };
    }
    function chooseScreen(index) {
        // Changing the setting rebuilds parts of the form and the page jumps to the top;
        // put it back.
        var fl = page.flickable;
        var keep = fl ? fl.contentY : 0;
        Qt.callLater(function () { if (fl) fl.contentY = keep; });
        keepScroll.keep = keep;
        keepScroll.restart();
        cfg_doorbellScreen = Math.min(index, 2);
        cfg_doorbellScreenName = index >= 2 && screens[index - 2] ? screens[index - 2].name : "";
    }

    Timer {
        id: keepScroll
        property real keep: 0
        interval: 60
        onTriggered: if (page.flickable) page.flickable.contentY = keep
    }

    Connections {
        target: haManager
        function onEntitiesRevisionChanged() { page._rebuildIds(); }
    }

    // Type an entity id, or pick one from Home Assistant's list with the button.
    component EntityPicker: RowLayout {
        id: picker
        property string value: ""
        property var domains: []
        signal edited(string value)

        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Controls.TextField {
            Layout.fillWidth: true
            text: picker.value
            placeholderText: picker.domains.length > 0 ? picker.domains[0] + "…" : ""
            onTextEdited: picker.edited(text.trim())
        }
        Controls.ToolButton {
            icon.name: "view-list-symbolic"
            enabled: menu.count > 0
            onClicked: menu.popup(this, 0, height)
            Controls.ToolTip.text: i18n("Pick from Home Assistant")
            Controls.ToolTip.visible: hovered
            Controls.ToolTip.delay: Kirigami.Units.toolTipDelay

            Controls.Menu {
                id: menu
                height: Math.min(implicitHeight, Kirigami.Units.gridUnit * 18)
                Repeater {
                    model: menu.visible ? page.idsFor(picker.domains) : (page.entityIds.length > 0 ? [""] : [])
                    delegate: Controls.MenuItem {
                        required property string modelData
                        text: modelData
                        onTriggered: picker.edited(modelData)
                    }
                }
            }
        }
    }

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing
        width: parent.width

        Kirigami.FormLayout {
            Layout.fillWidth: true

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: i18n("Camera")
            }

            EntityPicker {
                Kirigami.FormData.label: i18n("Camera:")
                domains: ["camera"]
                value: page.cfg_doorbellCameraEntity
                onEdited: function (value) { page.cfg_doorbellCameraEntity = value; }
            }

            Controls.CheckBox {
                Kirigami.FormData.label: i18n("Widget:")
                text: i18n("Show a door camera button")
                checked: page.cfg_doorbellShowButton
                onToggled: page.cfg_doorbellShowButton = checked
            }

            Controls.ComboBox {
                Kirigami.FormData.label: i18n("Picture from:")
                model: [i18n("Direct stream address"), i18n("Home Assistant")]
                currentIndex: page.cfg_doorbellStreamMode === 0 ? 0 : 1
                onActivated: function (index) { page.cfg_doorbellStreamMode = index; }
            }

            Controls.TextField {
                Kirigami.FormData.label: i18n("Stream address:")
                enabled: page.cfg_doorbellStreamMode === 0
                placeholderText: "rtsp://camera.example:8554/door"
                text: page.cfg_doorbellStreamUrl
                Layout.fillWidth: true
                onTextEdited: page.cfg_doorbellStreamUrl = text.trim()
            }

            Controls.ComboBox {
                Kirigami.FormData.label: i18n("Through Home Assistant:")
                model: [i18n("Fast snapshots (no sound)"), i18n("Live stream (sound, many seconds behind)")]
                currentIndex: page.cfg_doorbellHaMethod === 1 ? 1 : 0
                onActivated: function (index) { page.cfg_doorbellHaMethod = index; }
            }

            Controls.Label {
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                color: Kirigami.Theme.disabledTextColor
                text: i18n("A direct address is the fastest. If it cannot be opened, the picture comes through Home Assistant instead. The address is stored unencrypted, like the access token.")
            }

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: i18n("Sensors")
            }

            EntityPicker {
                Kirigami.FormData.label: i18n("Person at the door:")
                domains: ["binary_sensor", "input_boolean"]
                value: page.cfg_doorbellPersonEntity
                onEdited: function (value) { page.cfg_doorbellPersonEntity = value; }
            }

            EntityPicker {
                Kirigami.FormData.label: i18n("Doorbell button:")
                domains: ["binary_sensor", "input_boolean"]
                value: page.cfg_doorbellVisitorEntity
                onEdited: function (value) { page.cfg_doorbellVisitorEntity = value; }
            }

            EntityPicker {
                Kirigami.FormData.label: i18n("Privacy mode:")
                domains: ["input_boolean", "switch", "binary_sensor"]
                value: page.cfg_doorbellPrivacyEntity
                onEdited: function (value) { page.cfg_doorbellPrivacyEntity = value; }
            }

            Controls.Label {
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                color: Kirigami.Theme.disabledTextColor
                text: i18n("While the privacy entity is on, no picture or stream is shown anywhere and the pop-up stays closed.")
            }

            EntityPicker {
                Kirigami.FormData.label: i18n("Last person picture:")
                domains: ["image"]
                value: page.cfg_doorbellImageEntity
                onEdited: function (value) { page.cfg_doorbellImageEntity = value; }
            }

            Kirigami.Separator {
                Kirigami.FormData.isSection: true
                Kirigami.FormData.label: i18n("Pop-up")
            }

            Controls.CheckBox {
                Kirigami.FormData.label: i18n("Desktop:")
                text: i18n("Show a pop-up when someone is at the door")
                checked: page.cfg_doorbellPopupEnabled
                onToggled: page.cfg_doorbellPopupEnabled = checked
            }

            Controls.ComboBox {
                Kirigami.FormData.label: i18n("Corner:")
                enabled: page.cfg_doorbellPopupEnabled
                model: [i18n("Top left"), i18n("Top right"), i18n("Bottom left"), i18n("Bottom right")]
                currentIndex: Math.max(0, Math.min(3, page.cfg_doorbellCorner))
                onActivated: function (index) { page.cfg_doorbellCorner = index; }
            }

            Controls.ComboBox {
                id: screenCombo
                Kirigami.FormData.label: i18n("Monitor:")
                enabled: page.cfg_doorbellPopupEnabled
                // 0 = the screen in use, 1 = primary, 2.. = each monitor by name.
                model: {
                    var m = [i18n("The screen in use"), i18n("Primary screen")];
                    for (var i = 0; i < page.screens.length; i++) m.push(page.screenLabel(page.screens[i]));
                    return m;
                }
                currentIndex: {
                    if (page.cfg_doorbellScreen === 0) return 0;
                    if (page.cfg_doorbellScreen === 1) return 1;
                    for (var i = 0; i < page.screens.length; i++)
                        if (page.screens[i].name === page.cfg_doorbellScreenName) return i + 2;
                    return 1;
                }
                onActivated: function (index) { page.chooseScreen(index); }
            }

            // Where the pop-up will appear: your monitors to scale, the pop-up in its corner.
            // Click a monitor to pick it.
            Item {
                id: preview
                objectName: "popupPreview"
                Kirigami.FormData.label: i18n("Preview:")
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                implicitHeight: Kirigami.Units.gridUnit * 9

                readonly property var bounds: page.virtualBounds()
                readonly property real scale: Math.min(width / bounds.w, height / bounds.h)
                readonly property real offX: (width - bounds.w * scale) / 2
                readonly property real offY: (height - bounds.h * scale) / 2

                Repeater {
                    model: page.screens
                    delegate: Rectangle {
                        id: mon
                        required property var modelData
                        required property int index
                        readonly property bool target: page.cfg_doorbellScreen === 0 ? true
                            : page.cfg_doorbellScreen === 1 ? index === 0
                            : modelData.name === page.cfg_doorbellScreenName
                        x: preview.offX + (modelData.virtualX - preview.bounds.x) * preview.scale
                        y: preview.offY + (modelData.virtualY - preview.bounds.y) * preview.scale
                        width: modelData.width * preview.scale
                        height: modelData.height * preview.scale
                        radius: 3
                        color: Qt.alpha(Kirigami.Theme.textColor, target ? 0.12 : 0.05)
                        border.width: target ? 2 : 1
                        border.color: target ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, 0.35)
                        opacity: page.cfg_doorbellPopupEnabled ? 1 : 0.5

                        Controls.Label {
                            anchors.centerIn: parent
                            text: modelData.name + (index === 0 ? "\n" + i18n("primary") : "")
                            horizontalAlignment: Text.AlignHCenter
                            font: Kirigami.Theme.smallFont
                            color: Kirigami.Theme.disabledTextColor
                        }
                        // The pop-up: width, 16:9 picture and title bar, a gridUnit in from its corner.
                        Rectangle {
                            readonly property real pw: Math.min(parent.width, page.cfg_doorbellPopupWidth * preview.scale)
                            readonly property real ph: Math.min(parent.height, (page.cfg_doorbellPopupWidth * 9 / 16 + Kirigami.Units.gridUnit * 3) * preview.scale)
                            readonly property real gap: Kirigami.Units.gridUnit * preview.scale
                            width: pw
                            height: ph
                            x: (page.cfg_doorbellCorner === 0 || page.cfg_doorbellCorner === 2) ? gap : parent.width - pw - gap
                            y: page.cfg_doorbellCorner < 2 ? gap : parent.height - ph - gap
                            radius: 2
                            color: Kirigami.Theme.highlightColor
                            opacity: mon.target ? 0.85 : 0
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            enabled: page.cfg_doorbellPopupEnabled
                            onClicked: page.chooseScreen(mon.index + 2)
                        }
                    }
                }
            }

            Controls.SpinBox {
                implicitWidth: Kirigami.Units.gridUnit * 11
                Kirigami.FormData.label: i18n("Width:")
                enabled: page.cfg_doorbellPopupEnabled
                from: 240
                to: 1600
                stepSize: 20
                value: page.cfg_doorbellPopupWidth
                textFromValue: function (value) { return i18n("%1 px", value); }
                valueFromText: function (text) { return parseInt(text) || 420; }
                onValueModified: page.cfg_doorbellPopupWidth = value
            }

            Controls.SpinBox {
                implicitWidth: Kirigami.Units.gridUnit * 11
                Kirigami.FormData.label: i18n("Close after:")
                enabled: page.cfg_doorbellPopupEnabled
                from: 0
                to: 600
                value: page.cfg_doorbellCloseDelay
                textFromValue: function (value) { return i18np("%1 second clear", "%1 seconds clear", value); }
                valueFromText: function (text) { return parseInt(text) || 0; }
                onValueModified: page.cfg_doorbellCloseDelay = value
            }

            Controls.CheckBox {
                Kirigami.FormData.label: i18n("Sound:")
                text: i18n("Chime when the pop-up opens, and the stream's own sound")
                checked: page.cfg_doorbellSound
                onToggled: page.cfg_doorbellSound = checked
            }

            Controls.Label {
                Layout.fillWidth: true
                Layout.maximumWidth: Kirigami.Units.gridUnit * 24
                wrapMode: Text.WordWrap
                font: Kirigami.Theme.smallFont
                color: Kirigami.Theme.disabledTextColor
                text: i18n("The pop-up never takes keyboard focus and is not shown while a fullscreen window is active.")
            }
        }
    }
}
