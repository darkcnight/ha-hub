import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright
import "../theme"

// Full-width aircon tile. The top is a wide pill whose amber fill shows the target temperature:
// drag it left/right or scroll on it to change the temperature (sent once, on release or 600 ms
// after the last wheel notch), tap it to switch off (or on, in cool), hold or right-click for the
// detail page. One button per mode underneath.
GlassPanel {
    id: ac
    objectName: "climateTile"

    property var haManager: null
    property string entityId: ""
    property string label: ""
    property var strings: ({})
    signal detailsRequested(string entityId)

    EntityControl { id: ec; haManager: ac.haManager; entityId: ac.entityId; strings: ac.strings }

    readonly property var attrs: ec.entity && ec.entity.attributes ? ec.entity.attributes : ({})
    readonly property string mode: ec.available ? ec.entity.state : "off"
    readonly property bool running: ec.available && mode !== "off"
    readonly property var modes: Bright.climateModes(attrs)
    readonly property real step: Bright.climateRange(attrs).step
    readonly property bool hasTarget: attrs.temperature !== undefined && attrs.temperature !== null

    // Temperature shown while dragging or scrolling, until HA reports it (or 8 s pass). NaN = none.
    property real pendingTemp: NaN
    property real _dragStart: 0
    property int _wheelRemainder: 0
    readonly property real displayTemp: !isNaN(pendingTemp) ? pendingTemp : (hasTarget ? Number(attrs.temperature) : NaN)

    function call(service, data) {
        if (ec.available && haManager) haManager.callService("climate", service, entityId, data || {});
    }

    function toggle() {
        if (running) call("turn_off");
        else call("set_hvac_mode", { hvac_mode: modes.indexOf("cool") !== -1 ? "cool" : modes[0] });
    }

    function fmt(t) {
        if (isNaN(t)) return "--";
        return (step < 1 ? Number(t).toFixed(1) : String(Math.round(t))) + "°";
    }

    function _setPending(t) {
        pendingTemp = t;
        expiry.restart();
    }

    function send() {
        wheelDebounce.stop();
        if (isNaN(pendingTemp)) return;
        if (hasTarget && Number(attrs.temperature) === pendingTemp) { pendingTemp = NaN; return; }
        call("set_temperature", { temperature: pendingTemp });
        expiry.restart();
    }

    function drag(x, final) {
        if (!running) return;
        if (!pill._dragActive) {
            pill._dragActive = true;
            wheelDebounce.stop();
            _dragStart = isNaN(pendingTemp) ? Bright.climateStart(attrs) : pendingTemp;
        }
        _setPending(Bright.climateDrag(attrs, _dragStart, x - pillArea.pressX, pill.width));
        if (final) {
            pill._dragActive = false;
            send();
        }
    }

    function scroll(angleDeltaY) {
        if (!running) return;
        var r = Bright.wheelToNotches(_wheelRemainder, angleDeltaY);
        _wheelRemainder = r.remainder;
        if (r.notches === 0) return;
        var base = isNaN(pendingTemp) ? Bright.climateStart(attrs) : pendingTemp;
        _setPending(Bright.climateSnap(attrs, base + r.notches * step));
        wheelDebounce.restart();
    }

    onAttrsChanged: {
        if (!isNaN(pendingTemp) && !pill._dragActive && !wheelDebounce.running
                && hasTarget && Number(attrs.temperature) === pendingTemp) pendingTemp = NaN;
    }
    onRunningChanged: if (!running) { pendingTemp = NaN; wheelDebounce.stop(); pill._dragActive = false; }

    Timer { id: wheelDebounce; interval: 600; onTriggered: ac.send() }
    Timer {
        id: expiry
        interval: 8000
        onTriggered: if (!pill._dragActive && !wheelDebounce.running) { ac.pendingTemp = NaN; ac._wheelRemainder = 0; }
    }

    // The pill's contents. Drawn twice: light text over the empty track, and a dark copy
    // clipped to the amber fill, so text stays readable wherever the fill ends.
    component PillContent: RowLayout {
        property bool onFill: false
        spacing: Kirigami.Units.smallSpacing * 2

        Rectangle {
            implicitWidth: Kirigami.Units.iconSizes.medium + Kirigami.Units.smallSpacing * 2
            implicitHeight: implicitWidth
            radius: Skin.r(width / 2)
            color: Skin.retro ? Skin.win : onFill ? Qt.rgba(1, 1, 1, 0.55) : Qt.alpha(Kirigami.Theme.textColor, 0.12)
            border.width: Skin.wellBorderWidth
            border.color: Skin.border(Kirigami.Theme.textColor)
            Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

            Kirigami.Icon {
                anchors.centerIn: parent
                implicitWidth: Kirigami.Units.iconSizes.smallMedium
                implicitHeight: Kirigami.Units.iconSizes.smallMedium
                source: "temperature-cold-symbolic"
                isMask: true
                color: onFill ? Skin.activeText : Kirigami.Theme.textColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            PlasmaComponents3.Label {
                objectName: onFill ? "" : "nameLabel"
                color: onFill ? Skin.activeText : Kirigami.Theme.textColor
                Layout.fillWidth: true
                text: ac.label || ec.name
                elide: Text.ElideRight
                font.bold: true
            }

            PlasmaComponents3.Label {
                objectName: onFill ? "" : "stateLabel"
                color: onFill ? Skin.activeText : Kirigami.Theme.textColor
                Layout.fillWidth: true
                text: (ac.running ? Bright.climateModeName(ac.mode) : (ac.strings.off || "Off"))
                    + (ac.attrs.current_temperature !== undefined && ac.attrs.current_temperature !== null
                       ? " • room " + ac.attrs.current_temperature + "°" : "")
                elide: Text.ElideRight
                opacity: Skin.subOpacity
            }
        }

        PlasmaComponents3.Label {
            objectName: onFill ? "" : "tempLabel"
            // Retro: an LCD read-out (same in both copies, so the fill edge never splits it).
            readonly property bool lcd: Skin.retro && ac.running
            color: lcd ? Skin.lcdText : onFill ? Skin.activeText : Kirigami.Theme.textColor
            text: ac.running ? ac.fmt(ac.displayTemp) : (ac.strings.off || "Off")
            font.pixelSize: ac.running ? Kirigami.Units.gridUnit * (Skin.retro ? 2 : 1.7) : Kirigami.Units.gridUnit * 1.1
            font.bold: !lcd
            FontRole { family: parent.lcd ? Skin.readoutFamily : Skin.uiFamily }
            opacity: ac.running ? 1 : 0.6
            leftPadding: lcd ? Kirigami.Units.smallSpacing * 2 : 0
            rightPadding: leftPadding
            background: Rectangle {
                visible: parent.lcd
                color: Skin.lcdBg
                border.width: Skin.borderWidth
                border.color: Skin.line
                radius: 5
            }
        }
    }

    implicitHeight: col.implicitHeight + Kirigami.Units.smallSpacing * 4
    opacity: ec.available ? 1 : 0.45
    group: true

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Kirigami.Units.smallSpacing * 2
        spacing: Kirigami.Units.smallSpacing * 2

        Rectangle {
            id: pill
            objectName: "climatePill"
            property bool _dragActive: false

            Layout.fillWidth: true
            implicitHeight: Kirigami.Units.gridUnit * 3.4
            radius: Skin.r(Kirigami.Units.gridUnit * 1.1)
            color: Skin.trackFill(Kirigami.Theme.textColor)
            clip: true

            // The fill is a clipped window over a full-size rounded rectangle, so the left corners
            // stay round while the right edge stays flat.
            Item {
                id: fillWindow
                objectName: "tempFill"
                readonly property real fraction: ac.running && !isNaN(ac.displayTemp)
                    ? Math.max(0.06, Bright.climateFraction(ac.attrs, ac.displayTemp)) : 0
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: pill.width * fraction
                clip: true
                Behavior on width {
                    enabled: !pill._dragActive
                    NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    width: pill.width
                    height: pill.height
                    radius: pill.radius
                    color: Skin.tempFill
                    opacity: Skin.tempFillOpacity
                }

                PillContent {
                    onFill: true
                    width: pill.width - Kirigami.Units.smallSpacing * 2 - Kirigami.Units.largeSpacing
                    height: pill.height
                    x: Kirigami.Units.smallSpacing * 2
                }
            }

            // Light copy, clipped to the empty track to the right of the fill.
            Item {
                id: trackWindow
                x: fillWindow.width
                width: pill.width - x
                height: pill.height
                clip: true

                PillContent {
                    x: Kirigami.Units.smallSpacing * 2 - trackWindow.x
                    width: pill.width - Kirigami.Units.smallSpacing * 2 - Kirigami.Units.largeSpacing
                    height: pill.height
                }
            }

            InputArea {
                id: pillArea
                objectName: "climateToggle"
                anchors.fill: parent
                enabledInput: ec.available
                dragEnabled: ac.running
                wheelEnabled: ac.running
                cursorShape: ac.running ? Qt.SizeHorCursor : Qt.PointingHandCursor
                onTapped: ac.toggle()
                onDetailsRequested: ac.detailsRequested(ac.entityId)
                onDragMoved: function (x, y, final) { ac.drag(x, final); }
                onWheelMoved: function (angleDeltaY) { ac.scroll(angleDeltaY); }
            }

            // Retro: the outline goes on top of the fill, with a line where the fill ends.
            Rectangle {
                visible: Skin.retro && fillWindow.fraction > 0 && fillWindow.fraction < 1
                x: fillWindow.width - width
                width: Skin.borderWidth
                height: parent.height
                color: Skin.line
            }
            Rectangle {
                visible: Skin.retro
                anchors.fill: parent
                radius: pill.radius
                color: "transparent"
                border.width: Skin.borderWidth
                border.color: Skin.line
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: ac.modes

                delegate: Rectangle {
                    objectName: "modeChip"
                    required property string modelData
                    readonly property bool current: ac.mode === modelData

                    Layout.fillWidth: true
                    implicitHeight: Kirigami.Units.gridUnit * 1.8
                    property bool keyDown: false
                    radius: Skin.r(height / 2)
                    color: current ? Skin.selectedFill : Skin.wellFill(Kirigami.Theme.textColor)
                    border.width: Skin.wellBorderWidth
                    border.color: Skin.border(Kirigami.Theme.textColor)
                    KeyShadow { show: ec.available; down: parent.keyDown }
                    SelectedBar { selected: parent.current }
                    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }

                    PlasmaComponents3.Label {
                        anchors.centerIn: parent
                        text: Bright.climateModeName(modelData)
                        font.bold: current && !Skin.retro
                        FontRole {}
                        color: current ? Skin.activeText : Kirigami.Theme.textColor
                    }

                    InputArea {
                        anchors.fill: parent
                        enabledInput: ec.available
                        onTapped: ac.call("set_hvac_mode", { hvac_mode: modelData })
                        onDetailsRequested: ac.detailsRequested(ac.entityId)
                    }
                }
            }
        }
    }
}
