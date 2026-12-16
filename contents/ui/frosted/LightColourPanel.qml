import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// Colour and white choices beside the brightness pill on a light's detail page.
// Colour: seven swatches plus (+) for a wheel. White: steps across the bulb's own
// range plus a warm-to-cool bar. Any choice turns the light on. A choice shows at
// once and falls back to HA's value after 3 s if HA disagrees.
ColumnLayout {
    id: panel
    objectName: "lightColourPanel"

    property var haManager: null
    property string entityId: ""
    property var strings: ({})

    EntityControl { id: ec; haManager: panel.haManager; entityId: panel.entityId }

    readonly property var attrs: ec.entity && ec.entity.attributes ? ec.entity.attributes : ({})
    readonly property var modes: attrs.supported_color_modes || []
    readonly property bool hasColour: Bright.supportsColour(modes)
    readonly property bool hasWhite: Bright.supportsWhite(modes)
    readonly property int minK: attrs.min_color_temp_kelvin || 2200
    readonly property int maxK: attrs.max_color_temp_kelvin || 6500
    readonly property var whiteSteps: Bright.kelvinSteps(minK, maxK, 6)

    // -1 follows the light's current mode; a tap on the tabs pins one.
    property int tab: -1
    readonly property int shownTab: tab >= 0 ? tab
        : (!hasColour || (hasWhite && attrs.color_mode === "color_temp") ? 1 : 0)
    property bool wheelOpen: false

    property int pendingColour: -1
    property int pendingWhite: -1
    property var pendingHs: null
    property int pendingKelvin: 0
    readonly property int selectedColour: pendingHs ? -1 : (pendingColour >= 0 ? pendingColour : Bright.matchColourSwatch(attrs))
    readonly property int selectedWhite: pendingKelvin > 0 ? Bright.matchKelvin(whiteSteps, { color_mode: "color_temp", color_temp_kelvin: pendingKelvin })
        : (pendingWhite >= 0 ? pendingWhite : Bright.matchKelvin(whiteSteps, attrs))
    readonly property int shownKelvin: pendingKelvin > 0 ? pendingKelvin
        : (attrs.color_mode === "color_temp" && attrs.color_temp_kelvin ? attrs.color_temp_kelvin : Math.round((minK + maxK) / 2))
    readonly property var shownHs: pendingHs ? pendingHs : (attrs.hs_color || [0, 0])

    visible: hasColour || hasWhite
    spacing: Kirigami.Units.gridUnit * 0.75

    function send(data) {
        if (haManager && ec.available) haManager.callService("light", "turn_on", entityId, data);
        pendingTimer.restart();
    }

    function pickColour(i) {
        pendingWhite = -1; pendingKelvin = 0; pendingHs = null;
        pendingColour = i;
        send({ hs_color: Bright.COLOUR_SWATCHES[i] });
    }

    function pickWhite(i) {
        pendingColour = -1; pendingHs = null; pendingKelvin = 0;
        pendingWhite = i;
        send({ color_temp_kelvin: whiteSteps[i] });
    }

    function kelvinAt(x, w) {
        return Math.round(minK + Bright.clamp(x / w, 0, 1) * (maxK - minK));
    }

    Timer {
        id: pendingTimer
        interval: 3000
        onTriggered: { panel.pendingColour = -1; panel.pendingWhite = -1; panel.pendingHs = null; panel.pendingKelvin = 0; }
    }

    // Sends at most every 300 ms while dragging the wheel or the white bar.
    Timer {
        id: dragThrottle
        interval: 300
        property var data: null
        onTriggered: if (data) panel.send(data)
    }

    function dragSend(data, final) {
        dragThrottle.data = data;
        if (final) { dragThrottle.stop(); send(data); }
        else if (!dragThrottle.running) dragThrottle.start();
        pendingTimer.restart();
    }

    component Swatch: Item {
        id: sw
        property color fill
        property bool selected: false
        property string text: ""
        signal tapped()
        // Each swatch takes an equal share of the row and centres its dot in it.
        readonly property real size: Kirigami.Units.gridUnit * 1.5
        Layout.fillWidth: true
        implicitWidth: size
        implicitHeight: size

        Rectangle {
            anchors.centerIn: parent
            width: sw.size + 7
            height: width
            radius: Skin.retro ? dot.radius + 3 : width / 2
            color: "transparent"
            border.width: 2
            border.color: Kirigami.Theme.textColor
            visible: sw.selected
        }

        Rectangle {
            id: dot
            anchors.centerIn: parent
            width: sw.size
            height: sw.size
            radius: Skin.r(width / 2)
            color: sw.text ? Skin.faintFill(Kirigami.Theme.textColor) : sw.fill
            border.width: Skin.retro ? Skin.borderWidth : (sw.text ? 1 : 0)
            border.color: Skin.retro ? Skin.line : Qt.alpha(Kirigami.Theme.textColor, 0.35)

            PlasmaComponents3.Label {
                anchors.centerIn: parent
                visible: sw.text.length > 0
                text: sw.text
            }

            InputArea {
                anchors.fill: parent
                enabledInput: ec.available
                onTapped: sw.tapped()
            }
        }
    }

    Rectangle {
        objectName: "modeTabs"
        visible: panel.hasColour && panel.hasWhite
        Layout.fillWidth: true
        implicitHeight: Kirigami.Units.gridUnit * 1.6
        radius: Skin.r(height / 2)
        color: Skin.faintFill(Kirigami.Theme.textColor)
        border.width: Skin.wellBorderWidth
        border.color: Skin.border(Kirigami.Theme.textColor)

        RowLayout {
            anchors.fill: parent
            anchors.margins: 2 + Skin.wellBorderWidth
            spacing: 0

            Repeater {
                model: [panel.strings.colour || "Colour", panel.strings.white || "White"]

                delegate: Rectangle {
                    required property int index
                    required property string modelData
                    objectName: "modeTab"
                    readonly property bool current: panel.shownTab === index
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Skin.r(height / 2)
                    color: current ? Skin.activeFill : "transparent"
                    property bool active: current

                    PlasmaComponents3.Label {
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: parent.current ? Skin.activeText : Kirigami.Theme.textColor
                        FontRole {}
                    }

                    InputArea {
                        anchors.fill: parent
                        onTapped: { panel.tab = parent.index; panel.wheelOpen = false; }
                    }
                }
            }
        }
    }

    GridLayout {
        objectName: "colourSwatches"
        visible: panel.shownTab === 0 && !panel.wheelOpen
        columns: 4
        columnSpacing: 0
        rowSpacing: Kirigami.Units.smallSpacing * 2.5
        Layout.fillWidth: true

        Repeater {
            model: Bright.COLOUR_SWATCHES
            delegate: Swatch {
                required property int index
                required property var modelData
                objectName: "colourSwatch"
                fill: Bright.rgbHex(Bright.hsToRgb(modelData[0], modelData[1]))
                selected: panel.selectedColour === index
                onTapped: panel.pickColour(index)
            }
        }

        Swatch {
            objectName: "wheelButton"
            text: "+"
            selected: panel.shownTab === 0 && panel.selectedColour < 0 && panel.attrs.color_mode !== "color_temp" && ec.isOn
            onTapped: panel.wheelOpen = true
        }
    }

    ColumnLayout {
        visible: panel.shownTab === 0 && panel.wheelOpen
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        ColourWheel {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Kirigami.Units.gridUnit * 8
            implicitHeight: implicitWidth
            hue: panel.shownHs[0]
            saturation: panel.shownHs[1]
            onPicked: function (h, s) {
                panel.pendingColour = -1; panel.pendingWhite = -1; panel.pendingKelvin = 0;
                panel.pendingHs = [h, s];
                panel.dragSend({ hs_color: [h, s] }, false);
            }
            onReleased: if (panel.pendingHs) panel.dragSend({ hs_color: panel.pendingHs }, true)
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: doneLabel.implicitWidth + Kirigami.Units.gridUnit * 1.5
            implicitHeight: Kirigami.Units.gridUnit * 1.5
            property bool keyDown: false
            radius: Skin.r(height / 2)
            color: Skin.trackFill(Kirigami.Theme.textColor)
            border.width: Skin.wellBorderWidth
            border.color: Skin.border(Kirigami.Theme.textColor)
            KeyShadow { down: parent.keyDown }

            PlasmaComponents3.Label { id: doneLabel; anchors.centerIn: parent; text: panel.strings.done || "Done" }
            InputArea { anchors.fill: parent; onTapped: panel.wheelOpen = false }
        }
    }

    GridLayout {
        objectName: "whiteSwatches"
        visible: panel.shownTab === 1
        columns: 3
        columnSpacing: 0
        rowSpacing: Kirigami.Units.smallSpacing * 2.5
        Layout.fillWidth: true

        Repeater {
            model: panel.whiteSteps
            delegate: Swatch {
                required property int index
                required property int modelData
                objectName: "whiteSwatch"
                fill: Bright.rgbHex(Bright.kelvinToRgb(modelData))
                selected: panel.selectedWhite === index
                onTapped: panel.pickWhite(index)
            }
        }
    }

    ColumnLayout {
        visible: panel.shownTab === 1
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        Rectangle {
            id: kelvinBar
            objectName: "kelvinBar"
            Layout.fillWidth: true
            implicitHeight: Kirigami.Units.gridUnit * 1.3
            radius: Skin.r(height / 2)
            border.width: Skin.wellBorderWidth
            border.color: Skin.border(Kirigami.Theme.textColor)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Bright.rgbHex(Bright.kelvinToRgb(panel.minK)) }
                GradientStop { position: 0.5; color: Bright.rgbHex(Bright.kelvinToRgb((panel.minK + panel.maxK) / 2)) }
                GradientStop { position: 1; color: Bright.rgbHex(Bright.kelvinToRgb(panel.maxK)) }
            }

            Rectangle {
                width: 6
                height: parent.height + 6
                y: -3
                radius: 3
                x: (panel.shownKelvin - panel.minK) / Math.max(1, panel.maxK - panel.minK) * (kelvinBar.width - width)
                color: Skin.retro ? Skin.win : "white"
                border.width: Skin.borderWidth
                border.color: Skin.retro ? Skin.line : Qt.rgba(0, 0, 0, 0.35)
            }

            InputArea {
                anchors.fill: parent
                hoverHighlight: false
                dragEnabled: true
                enabledInput: ec.available
                onTapped: function (x, y) {
                    panel.pendingColour = -1; panel.pendingWhite = -1; panel.pendingHs = null;
                    panel.pendingKelvin = panel.kelvinAt(x, kelvinBar.width);
                    panel.send({ color_temp_kelvin: panel.pendingKelvin });
                }
                onDragMoved: function (x, y, final) {
                    panel.pendingColour = -1; panel.pendingWhite = -1; panel.pendingHs = null;
                    panel.pendingKelvin = panel.kelvinAt(x, kelvinBar.width);
                    panel.dragSend({ color_temp_kelvin: panel.pendingKelvin }, final);
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            PlasmaComponents3.Label { text: panel.strings.warm || "Warm"; opacity: 0.7 }
            Item { Layout.fillWidth: true }
            PlasmaComponents3.Label { objectName: "kelvinLabel"; text: panel.shownKelvin + " K"; opacity: 0.7 }
            Item { Layout.fillWidth: true }
            PlasmaComponents3.Label { text: panel.strings.cool || "Cool"; opacity: 0.7 }
        }
    }
}
