import QtQuick

// Retro mark for the selected one of a row of keys: a pink bar along the bottom edge.
// Draws nothing in the Default appearance.
Rectangle {
    property bool selected: false

    visible: Skin.retro && selected && parent
    anchors.left: parent ? parent.left : undefined
    anchors.right: parent ? parent.right : undefined
    anchors.bottom: parent ? parent.bottom : undefined
    anchors.leftMargin: Skin.keyRadius
    anchors.rightMargin: Skin.keyRadius
    anchors.bottomMargin: Skin.borderWidth + 1
    height: 3
    color: Skin.pink
}
