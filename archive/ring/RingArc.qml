import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami
import "brightness.js" as Bright

// One light's arc: a faint track plus an amber fill from the arc's start.
// Flat caps keep the 15° gaps between arcs clean.
Shape {
    id: arc

    property real centerX: 0
    property real centerY: 0
    property real radius: 0
    property real thickness: Kirigami.Units.gridUnit
    property real startDeg: 0
    property real sweepDeg: 90
    property real fraction: 0
    property bool available: true

    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    opacity: available ? 1 : 0.45

    ShapePath {
        strokeColor: Qt.alpha(Kirigami.Theme.textColor, 0.15)
        strokeWidth: arc.thickness
        fillColor: "transparent"
        capStyle: ShapePath.FlatCap
        PathAngleArc {
            centerX: arc.centerX
            centerY: arc.centerY
            radiusX: arc.radius
            radiusY: arc.radius
            startAngle: arc.startDeg
            sweepAngle: arc.sweepDeg
        }
    }

    ShapePath {
        strokeColor: arc.fraction > 0 ? Bright.AMBER : "transparent"
        strokeWidth: arc.thickness
        fillColor: "transparent"
        capStyle: ShapePath.FlatCap
        PathAngleArc {
            centerX: arc.centerX
            centerY: arc.centerY
            radiusX: arc.radius
            radiusY: arc.radius
            startAngle: arc.startDeg
            sweepAngle: Math.max(0.01, arc.sweepDeg * arc.fraction)
        }
    }
}
