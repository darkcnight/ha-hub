import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "brightness.js" as Bright

// Up to four lights as arcs around a centre circle. Tap or scroll an arc for that
// light, tap or scroll the centre for all of them, drag along an arc to set it.
Item {
    id: dial
    objectName: "ringDial"

    property var haManager: null
    property var lightIds: []
    property var labels: ({})
    property var strings: ({})
    signal detailsRequested(string entityId)

    property int _arcsReady: 0

    readonly property real thickness: Kirigami.Units.gridUnit * 0.9
    readonly property real ringRadius: Math.min(width, height) / 2 - thickness / 2 - Kirigami.Units.smallSpacing
    readonly property real centreRadius: ringRadius * 0.5
    readonly property var segments: Bright.ringSegments(lightIds.length)
    readonly property var geometry: ({
        cx: width / 2, cy: height / 2, radius: ringRadius, thickness: thickness,
        centreRadius: centreRadius, segments: segments, slop: Kirigami.Units.smallSpacing
    })
    readonly property var controllers: {
        var ready = _arcsReady;
        var list = [];
        for (var i = 0; i < arcs.count; i++) {
            var item = arcs.itemAt(i);
            if (item) list.push(item.controller);
        }
        return list;
    }
    readonly property int averagePct: {
        var pcts = [];
        for (var i = 0; i < controllers.length; i++) if (controllers[i].available) pcts.push(controllers[i].displayPct);
        return Bright.averagePct(pcts);
    }
    readonly property bool anyOn: {
        for (var i = 0; i < controllers.length; i++) if (controllers[i].available && controllers[i].displayOn) return true;
        return false;
    }

    function toggleAll() {
        if (!haManager) return;
        var avail = controllers.filter(function (c) { return c.available; });
        if (avail.length === 0) return;
        var service = Bright.toggleAllService(avail.map(function (c) { return c.isOn; }));
        avail.forEach(function (c) {
            haManager.callService("light", service, c.entityId, {});
        });
    }

    function scrollAll(dy) {
        controllers.forEach(function (c) { c.scroll(dy); });
    }

    Repeater {
        id: arcs
        model: dial.lightIds
        onItemAdded: dial._arcsReady++
        onItemRemoved: dial._arcsReady++

        delegate: Item {
            id: arcItem
            required property string modelData
            required property int index
            property alias controller: ctl
            readonly property var segment: dial.segments[index] || ({ start: 0, end: 0 })
            anchors.fill: parent

            BrightnessController { id: ctl; haManager: dial.haManager; entityId: arcItem.modelData }

            RingArc {
                centerX: dial.width / 2
                centerY: dial.height / 2
                radius: dial.ringRadius
                thickness: dial.thickness
                startDeg: arcItem.segment.start
                sweepDeg: arcItem.segment.end - arcItem.segment.start
                fraction: ctl.displayPct / 100
                available: ctl.available
            }

            // Side arcs get their label outside the ring; top and bottom arcs inside it.
            PlasmaComponents3.Label {
                readonly property real midRad: (arcItem.segment.start + arcItem.segment.end) / 2 * Math.PI / 180
                readonly property real cosMid: Math.cos(midRad)
                readonly property real sinMid: Math.sin(midRad)
                readonly property bool outside: Math.abs(cosMid) > 0.5
                readonly property real outerEdge: dial.ringRadius + dial.thickness / 2 + 2
                readonly property real innerRadius: (dial.centreRadius + dial.ringRadius - dial.thickness / 2) / 2
                readonly property real labelRadius: outside ? outerEdge : innerRadius
                readonly property real anchorX: dial.width / 2 + labelRadius * cosMid
                readonly property real room: outside
                    ? Math.max(0, cosMid > 0 ? dial.width - anchorX : anchorX)
                    : (dial.ringRadius - dial.thickness / 2 - dial.centreRadius) * 2.4
                width: Math.min(implicitWidth, room)
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                horizontalAlignment: outside ? (cosMid > 0 ? Text.AlignLeft : Text.AlignRight) : Text.AlignHCenter
                x: outside ? (cosMid > 0 ? anchorX : anchorX - width) : anchorX - width / 2
                y: dial.height / 2 + (outside ? dial.ringRadius * sinMid : innerRadius * sinMid) - height / 2
                text: !ctl.available ? (dial.strings.unavailable || "Unavailable") : (dial.labels[arcItem.modelData] || arcItem.modelData)
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.8
            }
        }
    }

    GlassPanel {
        anchors.centerIn: parent
        width: dial.centreRadius * 2
        height: width
        radius: width / 2

        Column {
            anchors.centerIn: parent

            PlasmaComponents3.Label {
                objectName: "centrePct"
                anchors.horizontalCenter: parent.horizontalCenter
                text: dial.anyOn ? dial.averagePct + "%" : (dial.strings.off || "Off")
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.6
                font.bold: true
            }

            PlasmaComponents3.Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: dial.strings.ringHint || "tap: all on/off"
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.7
            }
        }
    }

    InputArea {
        anchors.fill: parent
        wheelEnabled: true
        dragEnabled: true

        property int dragIndex: -1

        function hitAt(x, y) {
            return Bright.hitTest(x, y, dial.geometry);
        }

        onTapped: function (x, y) {
            var hit = hitAt(x, y);
            if (hit.kind === "centre") dial.toggleAll();
            else if (hit.kind === "arc") dial.controllers[hit.index].toggle();
        }

        onDetailsRequested: {
            var hit = hitAt(pressX, pressY);
            if (hit.kind === "arc") dial.detailsRequested(dial.lightIds[hit.index]);
        }

        onWheelMoved: function (dy, x, y) {
            var hit = hitAt(x, y);
            if (hit.kind === "centre") dial.scrollAll(dy);
            else if (hit.kind === "arc") dial.controllers[hit.index].scroll(dy);
        }

        onDragMoved: function (x, y, final) {
            if (dragIndex === -1) {
                var hit = hitAt(pressX, pressY);
                dragIndex = hit.kind === "arc" ? hit.index : -2;
            }
            if (dragIndex >= 0) {
                var angle = Bright.pointAngle(x, y, dial.width / 2, dial.height / 2);
                dial.controllers[dragIndex].setFromFraction(Bright.angleToFraction(angle, dial.segments[dragIndex]), final);
            }
            if (final) dragIndex = -1;
        }
    }
}
