import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.components 3.0 as PlasmaComponents3
import org.kde.kirigami as Kirigami
import "views" as Views
import "details" as Details
import "frosted" as Frosted

PlasmaComponents3.Page {
    id: fullRoot

    property var haManager: null
    property string favoriteEntities: ""
    property string activeDetailEntityId: ""
    property int layoutStyle: 0
    property string greetPerson: ""

    readonly property bool showDashboardTab: false // upstream placeholder tab, never built
    readonly property bool useFrosted: layoutStyle >= 1 && layoutStyle <= 3
        && !(showDashboardTab && mainTabBar.currentIndex === 0)

    signal configureRequested()

    readonly property bool hasData: {
        var rev = haManager ? haManager.entitiesRevision : 0;
        return !!haManager && !!haManager.entities && Object.keys(haManager.entities).length > 0;
    }

    readonly property real preferredPanelWidth: Math.round(Kirigami.Units.gridUnit * 22)
    readonly property real preferredPanelHeight: Math.round(Kirigami.Units.gridUnit * 27)

    implicitWidth: preferredPanelWidth
    implicitHeight: preferredPanelHeight

    // Opens at the preferred size; drag the popup's edge to resize it (Plasma remembers the size).
    // Small minimums as in upstream 1.1.0.
    Layout.preferredWidth: preferredPanelWidth
    Layout.preferredHeight: preferredPanelHeight
    Layout.minimumWidth: Kirigami.Units.gridUnit * 10
    Layout.minimumHeight: Kirigami.Units.gridUnit * 9

    readonly property string userName: {
        if (!haManager || !haManager.isConnected) return "";
        var rev = haManager.entitiesRevision;
        if (fullRoot.greetPerson.length > 0) {
            var gp = haManager.entities[fullRoot.greetPerson];
            return (gp && gp.attributes && gp.attributes.friendly_name) ? gp.attributes.friendly_name : "";
        }
        if (fullRoot.useFrosted) return "";
        var keys = Object.keys(haManager.entities);
        for (var i = 0; i < keys.length; i++) {
            if (keys[i].startsWith("person.")) {
                var p = haManager.entities[keys[i]];
                if (p && p.attributes && p.attributes.friendly_name) {
                    return p.attributes.friendly_name;
                }
            }
        }
        return "";
    }

    readonly property string greetingBase: {
        var hour = new Date().getHours();
        var greeting = i18n("Welcome");
        if (hour >= 5 && hour < 12) { greeting = i18n("Good morning"); }
        else if (hour >= 12 && hour < 18) { greeting = i18n("Good afternoon"); }
        else if (hour >= 18 && hour < 23) { greeting = i18n("Good evening"); }
        else { greeting = i18n("Good night"); }
        return fullRoot.userName.length > 0 ? (greeting + ", " + fullRoot.userName) : greeting;
    }

    readonly property string greetingText: fullRoot.greetingBase + "!"

    padding: Kirigami.Units.smallSpacing * 1.5

    header: ColumnLayout {
        spacing: 0
        visible: fullRoot.activeDetailEntityId.length === 0

        Frosted.FrostedHeader {
            visible: fullRoot.useFrosted
            Layout.fillWidth: true
            greeting: (haManager && haManager.isConnected) ? fullRoot.greetingBase : i18n("Home Assistant")
            subtitle: {
                if (!haManager) return i18n("Disconnected");
                if (!haManager.isConnected) return haManager.connectionStatus;
                return haManager.serverName + " • " + i18n("Connected");
            }
            connected: !!(haManager && haManager.isConnected)
            onConfigureRequested: fullRoot.configureRequested()
        }

        Views.HeaderView {
            visible: !fullRoot.useFrosted
            fullRoot: fullRoot
            haManager: fullRoot.haManager
            Layout.fillWidth: true
            onConfigureRequested: fullRoot.configureRequested()
        }

        PlasmaComponents3.TabBar {
            id: mainTabBar
            visible: haManager && haManager.isConnected && fullRoot.showDashboardTab
            Layout.fillWidth: true

            PlasmaComponents3.TabButton {
                text: i18n("Dashboard")
                icon.name: "view-grid-symbolic"
            }

            PlasmaComponents3.TabButton {
                text: i18n("Favorites")
                icon.name: "starred-symbolic"
            }
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: {
            // Keep the tiles on screen (dimmed, inactive) while reconnecting if states were loaded
            // before (from upstream 1.1.0); the header shows the connection status meanwhile.
            if (!haManager || (!haManager.isConnected && !fullRoot.hasData)) return authWizardComp;
            if (fullRoot.activeDetailEntityId.length > 0) return detailsPageComp;
            return fullRoot.useFrosted ? frostedViewComp : deviceViewComp;
        }
    }

    Component {
        id: detailsPageComp
        Details.DeviceDetailsPage {
            haManager: fullRoot.haManager
            primaryEntityId: fullRoot.activeDetailEntityId
            layoutStyle: fullRoot.layoutStyle
            onBackRequested: fullRoot.activeDetailEntityId = ""
        }
    }

    Component {
        id: deviceViewComp
        Views.DeviceListView {
            haManager: fullRoot.haManager
            enabled: !!fullRoot.haManager && fullRoot.haManager.isConnected
            opacity: enabled ? 1 : 0.55
            favoriteEntities: fullRoot.favoriteEntities
            activeTab: fullRoot.showDashboardTab ? mainTabBar.currentIndex : 1
            showDashboardTab: fullRoot.showDashboardTab
            onConfigureRequested: fullRoot.configureRequested()
            onOpenDetailsRequested: function(entId) {
                fullRoot.activeDetailEntityId = entId;
            }
        }
    }

    Component {
        id: frostedViewComp
        Frosted.FrostedView {
            haManager: fullRoot.haManager
            enabled: !!fullRoot.haManager && fullRoot.haManager.isConnected
            opacity: enabled ? 1 : 0.55
            favoriteEntities: fullRoot.favoriteEntities
            layoutStyle: fullRoot.layoutStyle
            onConfigureRequested: fullRoot.configureRequested()
            onOpenDetailsRequested: function(entId) {
                fullRoot.activeDetailEntityId = entId;
            }
        }
    }

    Component {
        id: authWizardComp
        Views.AuthWizardView {
            haManager: fullRoot.haManager
        }
    }
}
