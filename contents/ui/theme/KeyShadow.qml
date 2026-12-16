import QtQuick

// Hard offset shadow behind its parent, and the "pressed in" nudge. Draws nothing in the
// Default appearance. Put one inside any rounded Rectangle that acts as a key.
Rectangle {
    id: shadow

    // True while the key is held down: the shadow goes and the key moves into its place.
    property bool down: false
    // Extra condition, e.g. the entity is available (a see-through key would show its shadow).
    property bool show: true
    property real offset: Skin.keyShadow
    readonly property bool sunk: Skin.retro && show && down

    visible: Skin.retro && show && !down
    z: -1
    x: offset
    y: offset
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    radius: parent && parent.radius !== undefined ? parent.radius : 0
    color: Skin.line

    Translate {
        id: nudge
        x: shadow.sunk ? shadow.offset - 1 : 0
        y: shadow.sunk ? shadow.offset - 1 : 0
    }

    Component.onCompleted: if (parent) parent.transform = [nudge]
}
