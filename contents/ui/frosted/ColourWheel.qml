import QtQuick

// Hue and saturation wheel: hue runs round the rim, saturation from white at the centre.
// Emits picked(hue 0-360, saturation 0-100) while pressed, and released() at the end.
Item {
    id: wheel
    objectName: "colourWheel"

    property real hue: 0
    property real saturation: 0
    signal picked(real hue, real saturation)
    signal released()

    readonly property real radius: Math.min(width, height) / 2 - 2

    Canvas {
        anchors.fill: parent
        antialiasing: true
        onPaint: {
            var ctx = getContext("2d");
            var cx = width / 2, cy = height / 2, r = wheel.radius;
            ctx.clearRect(0, 0, width, height);
            for (var a = 0; a < 360; a += 3) {
                ctx.beginPath();
                ctx.moveTo(cx, cy);
                ctx.arc(cx, cy, r, (a - 1.5) * Math.PI / 180, (a + 3) * Math.PI / 180);
                ctx.closePath();
                var g = ctx.createRadialGradient(cx, cy, 0, cx, cy, r);
                g.addColorStop(0, "#ffffff");
                g.addColorStop(1, "hsl(" + a + ", 100%, 50%)");
                ctx.fillStyle = g;
                ctx.fill();
            }
        }
    }

    Rectangle {
        readonly property real rad: wheel.hue * Math.PI / 180
        readonly property real dist: wheel.saturation / 100 * wheel.radius
        x: wheel.width / 2 + Math.cos(rad) * dist - width / 2
        y: wheel.height / 2 + Math.sin(rad) * dist - height / 2
        width: 18
        height: 18
        radius: 9
        color: "transparent"
        border.color: "white"
        border.width: 3
    }

    MouseArea {
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        function pick(mx, my) {
            var dx = mx - wheel.width / 2, dy = my - wheel.height / 2;
            var h = (Math.atan2(dy, dx) * 180 / Math.PI + 360) % 360;
            var s = Math.min(1, Math.sqrt(dx * dx + dy * dy) / wheel.radius) * 100;
            wheel.picked(Math.round(h), Math.round(s));
        }

        onPressed: function (mouse) { pick(mouse.x, mouse.y); }
        onPositionChanged: function (mouse) { if (pressed) pick(mouse.x, mouse.y); }
        onReleased: wheel.released()
    }
}
