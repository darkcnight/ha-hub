import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import "../services" as Services
import "components" as Components
import "doorbell" as Doorbell
import "theme" as Theme

PlasmoidItem {
    id: root

    Plasmoid.icon: (haManagerService && haManagerService.isConnected) ? "network-server-symbolic" : "network-offline"
    Plasmoid.title: "HA-Hub"

    // Door camera page pinned open: clicking outside the widget no longer closes it.
    property bool pinned: false
    property bool doorPageOpen: false
    hideOnWindowDeactivate: !(pinned && doorPageOpen)

    toolTipMainText: (haManagerService && haManagerService.isConnected)
        ? (haManagerService.serverName || "Home Assistant")
        : "HA-Hub"

    toolTipSubText: {
        if (!haManagerService) return i18n("Disconnected");
        if (!haManagerService.isConnected) {
            return haManagerService.connectionStatus || i18n("Disconnected");
        }
        return i18n("Connected (%1:%2)", haManagerService.host, haManagerService.port);
    }

    readonly property string desktopEntityId: Plasmoid.configuration.desktopEntityId || ""
    readonly property string favoriteEntities: Plasmoid.configuration.favoriteEntities || ""
    readonly property int layoutStyle: Plasmoid.configuration.layoutStyle || 0
    readonly property string greetPerson: Plasmoid.configuration.greetPerson || ""

    // Appearance of the Control Centre and Tiles styles (theme/Skin.qml); Native never changes.
    Binding {
        target: Theme.Skin
        property: "appearance"
        value: root.layoutStyle >= 1 ? (Plasmoid.configuration.appearance || 0) : 0
    }

    function openConfiguration() {
        try {
            if (typeof Plasmoid.internalAction === "function") {
                var configAction = Plasmoid.internalAction("configure");
                if (configAction && typeof configAction.trigger === "function") {
                    configAction.trigger();
                    return;
                }
            }

            if (Plasmoid.contextualActions && Plasmoid.contextualActions.length > 0) {
                for (var i = 0; i < Plasmoid.contextualActions.length; i++) {
                    var act = Plasmoid.contextualActions[i];
                    if (act && (act.objectName === "configure" || (act.text && act.text.toLowerCase().indexOf("config") !== -1))) {
                        if (typeof act.trigger === "function") {
                            act.trigger();
                            return;
                        }
                    }
                }
            }
        } catch (e) {
            console.warn("HA-hub: Error opening settings:", e);
        }
    }

    Services.HAManager {
        id: haManagerService
        host: Plasmoid.configuration.host || ""
        port: Plasmoid.configuration.port || 8123
        useSsl: Plasmoid.configuration.useSsl || false
        accessToken: Plasmoid.configuration.accessToken || ""
        serverName: Plasmoid.configuration.serverName || "Home Assistant"
    }

    Component.onCompleted: {
        haManagerService.startAutoConnect();
    }

    // Doorbell camera. Does nothing until a camera is chosen in the Doorbell settings.
    Doorbell.DoorbellController {
        id: doorbellCtl
        haManager: haManagerService
        cameraEntity: Plasmoid.configuration.doorbellCameraEntity || ""
        personEntity: Plasmoid.configuration.doorbellPersonEntity || ""
        visitorEntity: Plasmoid.configuration.doorbellVisitorEntity || ""
        privacyEntity: Plasmoid.configuration.doorbellPrivacyEntity || ""
        imageEntity: Plasmoid.configuration.doorbellImageEntity || ""
        popupEnabled: Plasmoid.configuration.doorbellPopupEnabled || false
        closeDelay: Plasmoid.configuration.doorbellCloseDelay
        streamMode: Plasmoid.configuration.doorbellStreamMode
        streamUrl: Plasmoid.configuration.doorbellStreamUrl || ""
        haMethod: Plasmoid.configuration.doorbellHaMethod
        sound: Plasmoid.configuration.doorbellSound || false
        fullscreenActive: fullscreenLoader.item ? fullscreenLoader.item.fullscreen : false
        onSoundToggleRequested: function (on) { Plasmoid.configuration.doorbellSound = on; }
        onChimeRequested: if (chimeLoader.item) chimeLoader.item.play()
    }

    // Each of these needs a module that may be missing on another system, so each
    // sits behind its own Loader and is only created when the pop-up is switched on.
    readonly property bool doorbellPopupOn: doorbellCtl.popupEnabled && doorbellCtl.configured

    Loader {
        id: fullscreenLoader
        active: root.doorbellPopupOn
        source: "doorbell/FullscreenWatcher.qml"
        onStatusChanged: if (status === Loader.Error) console.warn("HA-hub: doorbell: no fullscreen detection (org.kde.taskmanager missing)")
    }

    Loader {
        id: chimeLoader
        active: root.doorbellPopupOn && doorbellCtl.sound
        source: "doorbell/Chime.qml"
    }

    Loader {
        id: popupLoader
        active: root.doorbellPopupOn
        source: "doorbell/DoorbellPopup.qml"
        onStatusChanged: if (status === Loader.Error) console.warn("HA-hub: doorbell: pop-up unavailable (org.kde.layershell missing)")
        onLoaded: {
            item.controller = doorbellCtl;
            item.corner = Qt.binding(function () { return Plasmoid.configuration.doorbellCorner; });
            item.popupWidth = Qt.binding(function () { return Plasmoid.configuration.doorbellPopupWidth; });
            item.activeScreen = Qt.binding(function () { return Plasmoid.configuration.doorbellScreen === 0; });
            item.screenName = Qt.binding(function () { return Plasmoid.configuration.doorbellScreen === 2 ? (Plasmoid.configuration.doorbellScreenName || "") : ""; });
            item.shown = Qt.binding(function () { return doorbellCtl.popupWanted; });
        }
    }

    // Frameless (default): Plasma's own dialog with its frame switched off. Off: the usual popup.
    readonly property bool floating: Plasmoid.configuration.floatingWindow !== false
    property bool hubOpen: false
    property bool popoutOpen: false

    // The monitor the doorbell pop-up settings point at (a named one, else the primary).
    function chosenScreen() {
        var list = Qt.application.screens;
        var name = Plasmoid.configuration.doorbellScreen === 2 ? (Plasmoid.configuration.doorbellScreenName || "") : "";
        for (var i = 0; i < list.length; i++) if (name.length > 0 && list[i].name === name) return list[i];
        return list.length > 0 ? list[0] : null;
    }
    property double hubClosedAt: 0

    compactRepresentation: CompactRepresentation {
        haManager: haManagerService
        onClicked: {
            if (!root.floating) root.expanded = !root.expanded;
            else if (root.hubOpen) root.hubOpen = false;
            // A click on the icon first deactivates (closes) the dialog; don't reopen it.
            else if (Date.now() - root.hubClosedAt > 300) root.hubOpen = true;
        }
    }

    Component {
        id: fullComp
        FullRepresentation {
            haManager: haManagerService
            favoriteEntities: root.favoriteEntities
            layoutStyle: root.layoutStyle
            greetPerson: root.greetPerson
            doorbell: doorbellCtl
            doorbellButton: (Plasmoid.configuration.doorbellShowButton || false) && doorbellCtl.configured
            widgetExpanded: root.floating ? root.hubOpen : root.expanded
            pinned: root.pinned
            onPinToggled: root.pinned = !root.pinned
            onDoorbellPageOpenChanged: root.doorPageOpen = doorbellPageOpen
            onConfigureRequested: { root.hubOpen = false; root.openConfiguration(); }
            onPopOutRequested: { root.hubOpen = false; root.expanded = false; root.popoutOpen = true; }
        }
    }
    // While floating, Plasma still wants a full representation; it is never opened.
    Component { id: emptyComp; Item {} }
    fullRepresentation: floating ? emptyComp : fullComp

    Loader {
        active: root.floating
        source: "HubDialog.qml"
        onLoaded: {
            item.content = fullComp;
            item.visualParent = Qt.binding(function () { return root.compactRepresentationItem; });
            item.location = Qt.binding(function () { return Plasmoid.location; });
            item.shown = Qt.binding(function () { return root.hubOpen; });
            item.keepOpen = Qt.binding(function () { return root.pinned && root.doorPageOpen; });
            item.closeRequested.connect(function () { root.hubClosedAt = Date.now(); root.hubOpen = false; });
        }
    }

    Loader {
        active: root.popoutOpen
        source: "doorbell/DoorbellWindow.qml"
        onLoaded: {
            item.controller = doorbellCtl;
            item.startWidth = Qt.binding(function () { return Plasmoid.configuration.doorbellPopupWidth; });
            item.targetScreen = root.chosenScreen();
            item.shown = true;
            item.closeRequested.connect(function () { root.popoutOpen = false; });
        }
    }
}
