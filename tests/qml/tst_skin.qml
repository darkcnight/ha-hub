import QtQuick
import QtTest
import org.kde.kirigami as Kirigami
import "../../contents/ui/frosted" as Frosted
import "../../contents/ui/theme" as Theme
import "../../contents/ui/frosted/brightness.js" as Bright

// The appearance layer: Default must give the values the components had before it existed.
TestCase {
    id: tc
    name: "Skin"
    when: windowShown
    width: 300
    height: 200

    Frosted.GlassPanel { id: panel; width: 100; height: 100 }
    Frosted.GlassPanel { id: round; width: 60; height: 60; radius: Theme.Skin.r(width / 2) }

    function same(a, b) { return String(a) === String(b); }

    function cleanup() { Theme.Skin.appearance = 0; }

    function test_default_matches_old_values() {
        compare(Theme.Skin.retro, false);
        compare(panel.radius, Kirigami.Units.gridUnit);
        compare(panel.border.width, 1);
        verify(same(panel.border.color, Qt.alpha(panel.Kirigami.Theme.textColor, Bright.GLASS_BORDER_ALPHA)));
        verify(same(panel.color, Qt.alpha(panel.Kirigami.Theme.textColor, Bright.GLASS_FILL_ALPHA)));
        compare(round.radius, 30);
        verify(same(Theme.Skin.fill, Bright.AMBER));
        verify(same(Theme.Skin.activeText, Bright.ON_TEXT));
        compare(Theme.Skin.shadowRoom, 0);
        compare(Theme.Skin.frameInset, 0);
    }

    function test_retro_swaps_the_look() {
        Theme.Skin.appearance = 1;
        compare(Theme.Skin.retro, true);
        compare(panel.border.width, 2);
        verify(same(panel.border.color, Theme.Skin.line));
        tryVerify(function () { return same(panel.color, Theme.Skin.win); });   // the fill animates
        compare(round.radius, Theme.Skin.keyRadius);
        panel.active = true;
        tryVerify(function () { return same(panel.color, Theme.Skin.pinkSoft); });
        panel.active = false;
    }

    function test_pressed_key_sinks_only_in_retro() {
        var shadow = null;
        for (var i = 0; i < panel.children.length; i++)
            if (panel.children[i].sunk !== undefined) shadow = panel.children[i];
        verify(shadow !== null);
        panel.keyDown = true;
        compare(shadow.visible, false);
        compare(shadow.sunk, false);
        Theme.Skin.appearance = 1;
        compare(shadow.sunk, true);
        panel.keyDown = false;
        compare(shadow.sunk, false);
    }
}
