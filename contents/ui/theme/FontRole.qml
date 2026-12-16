import QtQuick

// Gives its parent label a retro font family. Does nothing at all in the Default
// appearance, so labels keep whatever font they inherit.
Item {
    id: role
    property string family: Skin.labelFamily
    visible: false

    Binding {
        target: role.parent
        property: "font.family"
        value: role.family
        when: Skin.retro && role.parent !== null
    }
}
