pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import org.kde.kirigami as Kirigami
import org.kde.plasma.components 3.0 as PlasmaComponents3
import "../../services" as Services

Kirigami.ScrollablePage {
    id: dashboardSettings
    title: i18n("Dashboard")
    topPadding: Kirigami.Units.smallSpacing

    // The upstream "Dashboard" tab was never built (a placeholder); its switch is removed and the tab stays off.
    readonly property bool cfg_showDashboardDefault: false
    property bool cfg_showDashboard: false
    readonly property int cfg_layoutStyleDefault: 0
    property int cfg_layoutStyle: 0
    readonly property int cfg_appearanceDefault: 0
    property int cfg_appearance: 0
    readonly property string cfg_greetPersonDefault: ""
    property string cfg_greetPerson: ""

    property string cfg_host: ""
    property string cfg_port: "8123"
    property bool cfg_useSsl: false
    property string cfg_accessToken: ""

    Services.HAManager {
        id: haManager
        host: dashboardSettings.cfg_host
        port: parseInt(dashboardSettings.cfg_port) || 8123
        useSsl: dashboardSettings.cfg_useSsl
        accessToken: dashboardSettings.cfg_accessToken
    }

    Component.onCompleted: {
        if (!dashboardSettings.cfg_host || dashboardSettings.cfg_host.length === 0 ||
            !dashboardSettings.cfg_accessToken || dashboardSettings.cfg_accessToken.length === 0) {
            haManager.loadSharedCredentials();
        } else {
            haManager.startAutoConnect();
        }
        _rebuildPersonOptions();
    }

    // [{value, text}]: "No name" first, then every person.* sorted by name. The saved value is
    // kept as an entry even before entities load, so saving never wipes it. Only reassigned when
    // the list actually changes, so busy sensors don't reset the open dropdown.
    property var personOptions: [{ value: "", text: i18n("No name") }]
    property string _personKey: ""

    function _rebuildPersonOptions() {
        var list = [];
        var keys = Object.keys(haManager.entities || {});
        for (var i = 0; i < keys.length; i++) {
            if (!keys[i].startsWith("person.")) continue;
            var e = haManager.entities[keys[i]];
            var n = (e && e.attributes && e.attributes.friendly_name) || keys[i];
            list.push({ value: keys[i], text: n });
        }
        list.sort(function (a, b) { return a.text.localeCompare(b.text); });
        var saved = dashboardSettings.cfg_greetPerson;
        if (saved.length > 0 && !list.some(function (o) { return o.value === saved; }))
            list.push({ value: saved, text: saved });
        list.unshift({ value: "", text: i18n("No name") });
        var key = list.map(function (o) { return o.value + "|" + o.text; }).join(";");
        if (key === _personKey) return;
        _personKey = key;
        personOptions = list;
    }

    Connections {
        target: haManager
        function onEntitiesRevisionChanged() { dashboardSettings._rebuildPersonOptions(); }
    }
    onCfg_greetPersonChanged: _rebuildPersonOptions()

    ColumnLayout {
        spacing: Kirigami.Units.largeSpacing
        width: parent.width

        Kirigami.FormLayout {
            Layout.fillWidth: true

            Controls.ComboBox {
                id: layoutStyleCombo
                Kirigami.FormData.label: i18n("Style:")
                model: [i18n("Native"), i18n("Control Centre"), i18n("Tiles")]
                currentIndex: Math.max(0, Math.min(2, dashboardSettings.cfg_layoutStyle))
                onActivated: function (index) { dashboardSettings.cfg_layoutStyle = index; }
            }

            Controls.ComboBox {
                id: appearanceCombo
                Kirigami.FormData.label: i18n("Appearance:")
                // Only the Control Centre and Tiles styles have appearances.
                enabled: dashboardSettings.cfg_layoutStyle >= 1
                model: [i18n("Default"), i18n("Retro desktop")]
                currentIndex: Math.max(0, Math.min(1, dashboardSettings.cfg_appearance))
                onActivated: function (index) { dashboardSettings.cfg_appearance = index; }
            }

            Controls.ComboBox {
                id: greetPersonCombo
                Kirigami.FormData.label: i18n("Greet as:")
                model: dashboardSettings.personOptions
                textRole: "text"
                valueRole: "value"
                currentIndex: {
                    var opts = dashboardSettings.personOptions;
                    for (var i = 0; i < opts.length; i++)
                        if (opts[i].value === dashboardSettings.cfg_greetPerson) return i;
                    return 0;
                }
                onActivated: function (index) {
                    dashboardSettings.cfg_greetPerson = dashboardSettings.personOptions[index].value;
                }
            }
        }
    }
}
