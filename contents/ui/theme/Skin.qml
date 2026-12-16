pragma Singleton
import QtQuick

// The one place the frosted styles read their look from: colours, radii, borders,
// shadows and fonts. Appearance 0 (Default) returns exactly the values the components
// used before this file existed; appearance 1 (Retro desktop) swaps in a pastel
// "old desktop" look: cream keys with dark outlines, hard offset shadows, a gradient
// title bar and pixel fonts.
//
// The appearance is set once, from main.qml. A singleton is shared by every copy of the
// widget in the same plasmashell, so two copies cannot have different appearances.
QtObject {
    id: skin

    property int appearance: 0
    readonly property bool retro: appearance === 1
    readonly property var names: ["Default", "Retro desktop"]

    // Retro palette.
    readonly property color line: "#3f3145"      // outlines and text
    readonly property color mute: "#5f4b65"      // secondary text
    readonly property color win: "#efe2e5"       // window and key face
    readonly property color panel: "#e5d5dc"     // group panels
    readonly property color pink: "#d9649b"
    readonly property color blue: "#6c86d6"
    readonly property color pinkSoft: "#f0b5d0"  // "on" face
    readonly property color desk1: "#8a6593"
    readonly property color desk2: "#4d5491"
    readonly property color bar1: "#bd5f91"      // title bar gradient
    readonly property color bar2: "#5d72bd"
    readonly property color barText: "#ffffff"
    readonly property color lcdBg: "#20152a"
    readonly property color lcdText: "#7dffa0"

    // Default palette (the frosted glass look).
    readonly property color amber: "#ffb347"
    readonly property color darkText: "#1c1c1e"
    readonly property real glassFillAlpha: 0.07
    readonly property real glassBorderAlpha: 0.14

    // ---- Tokens the components bind to ----

    // Tokens that are functions take t, the caller's own Kirigami.Theme.textColor: the theme
    // colours belong to the place an item sits in, and a singleton sits nowhere.

    // Text on an "on"/selected face.
    readonly property color activeText: retro ? line : darkText
    readonly property real subOpacity: retro ? 0.85 : 0.7

    // Panels (tiles, keys, group boxes).
    readonly property real borderWidth: retro ? 2 : 1
    function border(t) { return retro ? line : Qt.alpha(t, glassBorderAlpha); }
    readonly property color activeFill: retro ? pinkSoft : Qt.rgba(1, 1, 1, 0.9)
    readonly property real keyRadius: 9
    readonly property real keyShadow: 3
    readonly property real windowShadow: 5

    // Bars and fills that show a level (brightness, temperature).
    readonly property color fill: retro ? pink : amber
    // The aircon temperature fill carries text, so it uses the soft pink in retro.
    readonly property color tempFill: retro ? pinkSoft : amber
    readonly property real tempFillOpacity: retro ? 1 : 0.85
    // The selected one of a row of choices (fan speed, aircon mode).
    readonly property color selectedFill: retro ? pinkSoft : amber
    // Idle chips, icon wells and tracks.
    function wellFill(t) { return retro ? win : Qt.alpha(t, 0.12); }
    function wellFillHover(t) { return retro ? Qt.darker(win, 1.05) : Qt.alpha(t, 0.2); }
    function trackFill(t) { return retro ? win : Qt.alpha(t, 0.1); }
    function faintFill(t) { return retro ? win : Qt.alpha(t, 0.08); }
    readonly property real wellBorderWidth: retro ? 2 : 0

    // A panel's fill. group = a box that holds other controls rather than a key.
    function panelFill(t, active, warmth, group) {
        if (retro) return active ? pinkSoft : (group ? panel : win);
        return active ? Qt.rgba(1, 1, 1, 0.9)
            : Qt.tint(Qt.alpha(t, glassFillAlpha), Qt.alpha(amber, warmth));
    }

    // Section boxes on the detail pages.
    function sectionFill(t) { return retro ? panel : Qt.alpha(t, glassFillAlpha); }

    // Corner radius: the component's own radius by default, capped to a key corner in retro
    // (so circles and pills become rounded squares).
    function r(own) {
        return retro ? Math.min(own, keyRadius) : own;
    }

    // Space the retro window frame takes inside the popup: outline side, and shadow side.
    readonly property real frameInset: retro ? 6 : 0
    readonly property real frameInsetFar: retro ? 6 + windowShadow : 0

    // Room a layout leaves on the right and bottom so hard shadows are not clipped.
    readonly property real shadowRoom: retro ? keyShadow + 1 : 0

    // ---- Fonts (bundled, SIL Open Font License 1.1; see contents/fonts) ----
    // Loaded the first time the retro appearance is switched on. Until loaded, or if a
    // file is missing, the families fall back to the system font.
    readonly property Component _fontLoader: Component { FontLoader {} }
    property var _fonts: ({})
    function _loadFonts() {
        if (_fonts.ui) return;
        var dir = Qt.resolvedUrl("../../fonts/");
        _fonts = {
            ui: _fontLoader.createObject(skin, { source: dir + "Archivo-Regular.ttf" }),
            uiBold: _fontLoader.createObject(skin, { source: dir + "Archivo-Bold.ttf" }),
            pixel: _fontLoader.createObject(skin, { source: dir + "Silkscreen-Regular.ttf" }),
            lcd: _fontLoader.createObject(skin, { source: dir + "VT323-Regular.ttf" })
        };
    }
    onAppearanceChanged: if (appearance === 1) _loadFonts()

    function _family(loader, fallback) {
        return retro && loader && loader.status === FontLoader.Ready ? loader.font.family : fallback;
    }

    readonly property string systemFamily: Qt.application.font.family
    // Body text.
    readonly property string uiFamily: _family(_fonts.ui, systemFamily)
    // Short labels on keys and the title bar (pixel font in retro).
    readonly property string labelFamily: _family(_fonts.pixel, uiFamily)
    // Big read-outs (LCD font in retro).
    readonly property string readoutFamily: _family(_fonts.lcd, uiFamily)
}
